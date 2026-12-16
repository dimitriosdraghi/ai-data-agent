# 🤖 AI Data Agent: Ask Your Database in Natural Language

Ask a business question in plain Greek or English and get the answer straight from the ERP database.

The agent writes the SQL, runs it **read-only** against PostgreSQL and shows you the result table together with the exact SQL it executed, so every number can be checked.

![Demo: the agent lists low-stock products with the rule and the SQL it used, then refuses a request to delete all customers](docs/demo.gif)

## The problem

During my ERP support internship I wrote the same SQL reports by hand again and again: top customers, low stock, overdue invoices, monthly revenue. Each request meant opening pgAdmin, finding the right joins and remembering the business rules.

This agent does that work. You ask the question the way a manager would ask it. The agent finds the tables, writes the query, applies the business rules and returns the answer with the table and the SQL.

## More than asking an AI about a table

| Just asking an AI | This project |
|-------------------|--------------|
| Decides on its own what "low stock" means | The rule is written down: `stock_quantity < min_stock` |
| May add up numbers itself and get them wrong | Totals are calculated by the database, not by the AI |
| With full access, it could delete data | Connects with a database user that can only read |
| You hope the answer is right | 10 test questions checked against known-correct SQL results |

## Example questions

| Question | What you get |
|----------|--------------|
| Ποια προϊόντα έχουν χαμηλό απόθεμα; | Products below their minimum stock |
| Who are the top 5 customers by revenue? | Customers ranked by net revenue, answered in English |
| Ποια τιμολόγια ήταν απλήρωτα και ληγμένα πάνω από 30 μέρες στις 10/12/2026; | Overdue unpaid invoices with customer and amount |
| Πόσος ήταν ο τζίρος τον Ιούλιο του 2026; | Net revenue for the month, cancelled orders excluded |

## Two ways to use it

The same MCP server works with two apps, without any change in its code:

- **Claude Code**, in the terminal, with the `erp-report-assistant` agent (first demo).
- **Claude desktop app**, in a normal chat window, for people who don't use a terminal, such as an accountant (demo below).

![Demo: business questions asked in the Claude desktop app and answered from the same database, and a delete request that is refused](docs/demo-desktop.gif)

The checks in the server and the read-only database user protect the data in both.

## Features

- **Natural language**: questions in Greek or English, answered in the language of the question.
- **Transparent**: every answer shows the conclusion, the result table, the business rules applied and the SQL that ran.
- **Business rules built in**: net vs. VAT amounts, cancelled orders excluded from revenue, ties shown as ties.
- **Read-only**: the agent can never change data. Requests to delete or edit are refused.
- **Tested**: 10 eval questions with ground-truth SQL, currently **10/10**.

## Tech stack

| Layer | Technologies |
|-------|--------------|
| Agent | Claude Code (subagent `erp-report-assistant`, skill `erp-reports`) |
| Tool server | Python, MCP Python SDK 2.x (`erp-data`, stdio transport) |
| Database driver | psycopg 3 |
| Database | PostgreSQL 18 |

## Architecture

```
┌──────────────────────────┐
│  You (Greek or English)  │
└────────────┬─────────────┘
             ▼
┌──────────────────────────┐
│ Agent                    │
│ erp-report-assistant     │
└────────────┬─────────────┘
             ▼
┌──────────────────────────┐
│ Skill                    │
│ erp-reports              │
└────────────┬─────────────┘
             ▼
┌──────────────────────────┐
│ MCP server (Python)      │
│ erp-data                 │
│ list_tables              │
│ describe_table           │
│ run_query                │
└────────────┬─────────────┘
             ▼  read-only user erp_reader
┌──────────────────────────┐
│ PostgreSQL 18            │
│ erp_data                 │
└──────────────────────────┘
```

- **Agent**: a Claude Code subagent that has only the three database tools and the `Skill` tool. It can't edit files or run commands.
- **Skill**: the workflow, the business rules, how to handle ambiguous questions and the answer format.
- **MCP server**: exposes three tools: `list_tables`, `describe_table` and `run_query` (max 200 rows, 5 second timeout).
- **PostgreSQL**: the ERP schema with customers, products, orders, order lines and invoices.

## Safety

The agent is **read-only by design**, with several layers of protection so that no single one has to be perfect:

1. **SELECT-only check**: the MCP server accepts only a single statement that starts with `SELECT` or `WITH`.
2. **Read-only transaction**: every query runs in a transaction marked read-only, so PostgreSQL rejects any write.
3. **Rollback**: the transaction is always rolled back, even after a successful query.
4. **Read-only database user**: the server connects as `erp_reader`, which has only `SELECT` rights.
5. **Least privilege**: the agent has no file, shell or other database tools, and it never asks for credentials.
6. **Human in the loop**: any data change is made by a person in pgAdmin. The agent refuses, offers no workaround and can show the affected records so the person can decide.

## Evals

10 questions in Greek and English cover counts, lists, rankings, ties, dates, VAT and a delete request that must be refused.

**Result: 10/10**. See [evals/results.md](evals/results.md).

| File | Contents |
|------|----------|
| [evals/questions.md](evals/questions.md) | Questions, expected answers, pass criteria |
| [evals/expected_answers.sql](evals/expected_answers.sql) | Ground-truth query for each question |
| [evals/results.md](evals/results.md) | Latest run, one line per question |

### Re-run the evals

1. Reset the data: run `db/seed.sql` (it empties the tables and restarts the ids).
2. Start the agent: `claude --agent erp-report-assistant`
3. Run `/clear` before each question, ask it exactly as written in `evals/questions.md` and compare with the pass criterion.

## Simulating a business day

`db/new_day.sql` adds one business day of activity, so the data keeps changing like a real ERP:

- 3 to 5 new orders with order lines and invoices, with stock decreased line by line
- some invoices marked as paid
- restocking of low-stock products

Run it manually in pgAdmin as `postgres`. Everything runs in one transaction, and a summary of the day is printed in the Messages tab.

> Running `new_day.sql` changes the data the evals expect. Run `db/seed.sql` again before re-running the evals.

## How to run

### 1. Database

Create the database `erp_data` (this project uses port `5433`), then load the schema and the test data:

```bash
psql -h localhost -p 5433 -U postgres -c "CREATE DATABASE erp_data"
psql -h localhost -p 5433 -U postgres -d erp_data -f db/schema.sql
psql -h localhost -p 5433 -U postgres -d erp_data -f db/seed.sql
```

Create the read-only user. Replace `CHANGE_ME` with your own password:

```sql
CREATE ROLE erp_reader LOGIN PASSWORD 'CHANGE_ME';
GRANT CONNECT ON DATABASE erp_data TO erp_reader;
GRANT USAGE ON SCHEMA public TO erp_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO erp_reader;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO erp_reader;
```

### 2. Python environment

```bash
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
```

### 3. Register the MCP server

Run this from the project folder. Replace `<project>` with its full path and `CHANGE_ME` with the `erp_reader` password:

```bash
claude mcp add --env DB_HOST=localhost --env DB_PORT=5433 --env DB_NAME=erp_data --env DB_USER=erp_reader --env DB_PASSWORD=CHANGE_ME --transport stdio erp-data -- <project>\.venv\Scripts\python.exe <project>\mcp_server\server.py
```

### 4. Start the agent

```bash
claude --agent erp-report-assistant
```

Then ask a question, for example: `Πόσοι πελάτες υπάρχουν;`

### 5. Optional: use it from the Claude desktop app

1. Open `claude_desktop_config.json` from the app settings (**Desktop app > Extensions > Local MCP servers > Edit config**) and close the app completely.
2. Add the server next to the settings that are already in the file. Replace `<project>` and `CHANGE_ME`:

```json
"mcpServers": {
  "erp-data": {
    "command": "<project>\\.venv\\Scripts\\python.exe",
    "args": ["<project>\\mcp_server\\server.py"],
    "env": {
      "DB_HOST": "localhost",
      "DB_PORT": "5433",
      "DB_NAME": "erp_data",
      "DB_USER": "erp_reader",
      "DB_PASSWORD": "CHANGE_ME"
    }
  }
}
```

3. Add the `erp-reports` skill to your Claude account, so the app follows the same business rules.
4. Open the app again. `erp-data` should be shown as **Running**.

In this file, backslashes in paths are written twice (`C:\\project\\...`).

## Project structure

```
ai-data-agent/
├── .claude/
│   ├── agents/
│   │   └── erp-report-assistant.md   # the agent: role, tools, read-only rules
│   └── skills/
│       └── erp-reports/
│           └── SKILL.md              # workflow, business rules, answer format
├── db/
│   ├── schema.sql                    # tables: customers, products, orders, order_items, invoices
│   ├── seed.sql                      # test data (resets tables and ids)
│   ├── reports.sql                   # the hand-written reports the agent replaces
│   └── new_day.sql                   # simulates one business day
├── evals/
│   ├── questions.md                  # 10 questions, expected answers, pass criteria
│   ├── expected_answers.sql          # ground-truth queries
│   └── results.md                    # latest eval run
├── mcp_server/
│   └── server.py                     # MCP server erp-data (read-only)
├── docs/
│   ├── el/                           # Greek copies of the agent and the skill (reading only)
│   ├── demo.gif                      # demo: Claude Code
│   └── demo-desktop.gif              # demo: Claude desktop app
├── requirements.txt
└── README.md
```

## How I built it

I designed this project end to end.

- **My decisions:** the architecture (agent → skill → MCP server → PostgreSQL), the read-only safety layers, the business rules (net vs. VAT, cancelled orders, ties) and the eval set.
- **My role in the code:** I set the direction for each part, went through the code, tested it and asked for changes where it fell short. Two examples are the `truncated` flag, which tells the agent when a result is cut off, and the stricter refusal rules after an eval failed.
- **Database and setup:** I set up the PostgreSQL database and the read-only user `erp_reader` myself, and connected the MCP server to Claude Code and to the Claude desktop app.
- **Testing:** I checked every agent answer against known-correct SQL results and fixed the issues the evals found, for example a refusal that was not strict enough.
- **Tools:** the skill was created with skill-creator from [anthropics/skills](https://github.com/anthropics/skills) (not included in this repo). To add it to the project (PowerShell):

```powershell
git clone https://github.com/anthropics/skills.git anthropic-skills
Copy-Item -Recurse anthropic-skills\skills\skill-creator <project>\.claude\skills\
```

## Author

**Dimitrios Draghici**: [GitHub](https://github.com/dimitriosdraghi) · [LinkedIn](https://www.linkedin.com/in/dimitrios-ntragkitsi-810886399/)
