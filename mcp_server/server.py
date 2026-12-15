"""MCP server exposing read-only access to a PostgreSQL database."""

import datetime
import decimal
import os
import re
import uuid

import psycopg
from psycopg.rows import dict_row
from mcp.server import MCPServer
from mcp.server.mcpserver.exceptions import ToolError

MAX_ROWS = 200
STATEMENT_TIMEOUT_MS = 5000

mcp = MCPServer("postgres")


def _connect() -> psycopg.Connection:
    required = ["DB_HOST", "DB_PORT", "DB_NAME", "DB_USER", "DB_PASSWORD"]
    missing = [name for name in required if not os.environ.get(name)]
    if missing:
        raise RuntimeError(f"Missing environment variables: {', '.join(missing)}")
    return psycopg.connect(
        host=os.environ["DB_HOST"],
        port=os.environ["DB_PORT"],
        dbname=os.environ["DB_NAME"],
        user=os.environ["DB_USER"],
        password=os.environ["DB_PASSWORD"],
        row_factory=dict_row,
    )


def _to_json_value(value):
    # Dates, times, amounts and similar types are returned as text.
    if isinstance(value, (decimal.Decimal, datetime.date, datetime.time,
                          datetime.timedelta, uuid.UUID)):
        return str(value)
    return value


def _serialize(rows: list[dict]) -> list[dict]:
    return [{key: _to_json_value(val) for key, val in row.items()} for row in rows]


def _strip_leading_comments(sql: str) -> str:
    text = sql
    while True:
        text = text.lstrip()
        if text.startswith("--"):
            newline = text.find("\n")
            text = "" if newline == -1 else text[newline + 1:]
        elif text.startswith("/*"):
            end = text.find("*/")
            text = "" if end == -1 else text[end + 2:]
        else:
            return text


def _validate_select(sql: str) -> str:
    body = _strip_leading_comments(sql).rstrip()
    while body.endswith(";"):
        body = body[:-1].rstrip()
    if not body:
        raise ToolError("The query is empty.")
    if ";" in body:
        raise ToolError("Only a single statement is allowed.")
    match = re.match(r"[A-Za-z]+", body)
    keyword = match.group(0).upper() if match else ""
    if keyword not in ("SELECT", "WITH"):
        raise ToolError(
            "Only SELECT queries (optionally starting with WITH) are allowed."
        )
    return body


@mcp.tool()
def list_tables() -> list[str]:
    """List the tables in the public schema."""
    with _connect() as conn, conn.cursor() as cur:
        cur.execute(
            """
            SELECT table_name
            FROM information_schema.tables
            WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
            ORDER BY table_name
            """
        )
        return [row["table_name"] for row in cur.fetchall()]


@mcp.tool()
def describe_table(table_name: str) -> dict:
    """Describe a table in the public schema: columns, primary key and foreign keys."""
    with _connect() as conn, conn.cursor() as cur:
        cur.execute(
            """
            SELECT a.attname AS name,
                   format_type(a.atttypid, a.atttypmod) AS type,
                   a.attnotnull AS required
            FROM pg_attribute a
            JOIN pg_class c ON c.oid = a.attrelid
            JOIN pg_namespace n ON n.oid = c.relnamespace
            WHERE n.nspname = 'public'
              AND c.relname = %s
              AND c.relkind IN ('r', 'p')
              AND a.attnum > 0
              AND NOT a.attisdropped
            ORDER BY a.attnum
            """,
            (table_name,),
        )
        columns = cur.fetchall()
        if not columns:
            raise ToolError(f"Table '{table_name}' was not found in schema public.")

        cur.execute(
            """
            SELECT a.attname AS column_name
            FROM pg_constraint con
            JOIN pg_class c ON c.oid = con.conrelid
            JOIN pg_namespace n ON n.oid = c.relnamespace
            CROSS JOIN LATERAL unnest(con.conkey) WITH ORDINALITY AS k(attnum, pos)
            JOIN pg_attribute a ON a.attrelid = con.conrelid AND a.attnum = k.attnum
            WHERE con.contype = 'p' AND n.nspname = 'public' AND c.relname = %s
            ORDER BY k.pos
            """,
            (table_name,),
        )
        primary_key = [row["column_name"] for row in cur.fetchall()]

        cur.execute(
            """
            SELECT con.conname AS constraint_name,
                   a.attname AS column_name,
                   rn.nspname AS references_schema,
                   rc.relname AS references_table,
                   ra.attname AS references_column
            FROM pg_constraint con
            JOIN pg_class c ON c.oid = con.conrelid
            JOIN pg_namespace n ON n.oid = c.relnamespace
            JOIN pg_class rc ON rc.oid = con.confrelid
            JOIN pg_namespace rn ON rn.oid = rc.relnamespace
            CROSS JOIN LATERAL unnest(con.conkey, con.confkey)
                WITH ORDINALITY AS k(attnum, ref_attnum, pos)
            JOIN pg_attribute a ON a.attrelid = con.conrelid AND a.attnum = k.attnum
            JOIN pg_attribute ra ON ra.attrelid = con.confrelid AND ra.attnum = k.ref_attnum
            WHERE con.contype = 'f' AND n.nspname = 'public' AND c.relname = %s
            ORDER BY con.conname, k.pos
            """,
            (table_name,),
        )
        foreign_keys = cur.fetchall()

    return {
        "table": table_name,
        "columns": columns,
        "primary_key": primary_key,
        "foreign_keys": foreign_keys,
    }


@mcp.tool()
def run_query(sql: str) -> dict:
    """Run a single read-only SELECT query (max 200 rows, 5 second timeout).

    Returns the rows and a 'truncated' flag that is true when more rows existed.
    """
    body = _validate_select(sql)
    # One extra row is fetched to detect truncation.
    # The newline keeps a trailing line comment from swallowing the closing parenthesis.
    limited = f"SELECT * FROM (\n{body}\n) AS q LIMIT {MAX_ROWS + 1}"

    with _connect() as conn:
        conn.read_only = True
        try:
            with conn.cursor() as cur:
                cur.execute(f"SET LOCAL statement_timeout = {STATEMENT_TIMEOUT_MS}")
                cur.execute(limited)
                rows = cur.fetchall()
        except psycopg.errors.QueryCanceled:
            raise ToolError(
                f"The query exceeded the {STATEMENT_TIMEOUT_MS // 1000} second time limit."
            )
        except psycopg.errors.ReadOnlySqlTransaction:
            raise ToolError("The query tried to modify data, which is not allowed.")
        except psycopg.Error as exc:
            raise ToolError(f"Query failed: {exc}")
        finally:
            conn.rollback()

    truncated = len(rows) > MAX_ROWS
    return {"rows": _serialize(rows[:MAX_ROWS]), "truncated": truncated}


if __name__ == "__main__":
    mcp.run(transport="stdio")
