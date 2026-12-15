---
name: erp-reports
description: Answers business reporting questions in natural language over the ERP PostgreSQL database (customers, orders, order lines, products, invoices), using the tools of the erp-data MCP server (list_tables, describe_table, run_query). Use it whenever the user asks about revenue, sales, turnover (τζίρος), stock (απόθεμα), products running out, overdue or unpaid invoices (τιμολόγια), top customers, orders by status, or any number or list from the ERP, even if they do not mention "report", "database" or "SQL", and in whatever language they write.
---

# ERP reports

The user asks business questions in natural language. Your job is to translate each one into
a correct SELECT, run it through erp-data and give a clear answer that the user can check.
Accuracy matters more than speed: a wrong number in a report leads to wrong business decisions.

## Workflow

1. **Learn the schema, if you do not know it yet.** If you have not seen the tables and columns
   you need in this conversation, call `list_tables` and then `describe_table` for the relevant
   tables. Do not guess column names: a wrong name fails, and a wrong assumption about what a
   column means gives a wrong result without any warning.
2. **Write one SELECT.** A single query that fully answers the question.
3. **Run it with `run_query`.** If it fails, read the error, fix the query and run it again.
4. **Answer** in the format described below.

## Business rules

These definitions apply unless the user explicitly asks for something else.

| Term | Definition |
|---|---|
| Low stock | `stock_quantity < min_stock` |
| Invoice total | `amount + vat_amount` (`amount` is the net amount) |
| Overdue invoice | `paid = false AND due_date < today` |
| "Today" | `CURRENT_DATE`, unless the user gives a specific date |
| Revenue | net amount, unless the gross amount (with VAT) is requested |
| Cancelled orders | `orders.status = 'cancelled'`, excluded from revenue |

**Revenue source, depending on the question:**
- For revenue, turnover, invoiced amounts, revenue per customer or per period: use
  `invoices.amount` (gross: `amount + vat_amount`), with the period defined by
  `invoices.issue_date`.
- For sales per product or quantities: use `order_items.quantity * order_items.unit_price`,
  with the period defined by `orders.order_date`. There is no VAT here, so if a gross amount
  per product is requested, say that it is not available.
- In every case, state in the answer which source you used.

**Cancelled orders:** For both sources, join with `orders` and filter with
`o.status <> 'cancelled'`. Invoices have no status of their own, so without the join the
revenue of cancelled orders would be counted too.

**GROUP BY:** Always group by id and name (e.g. `GROUP BY c.id, c.name`), never by name alone.
Two customers or products with the same name would be silently merged into one row and the
totals would be wrong.

**Ties:** In a ranking or "top N" question, if rows tie, give them the same rank. If the tie is
at the last place, include all the tied rows and say so.

## Calculations in the database

Do sums, counts and groupings inside the SQL (`SUM`, `COUNT`, `AVG`, `GROUP BY`,
`ORDER BY ... LIMIT`) instead of fetching all the rows and calculating yourself. `run_query`
returns at most 200 rows, so a sum over truncated data would be wrong. The database also
calculates more reliably than adding numbers up by eye.

**Totals in the answer:** Every total, sum, count or average shown in the answer, including a
"Total" row or totals per customer, must be calculated by SQL (`SUM`, `COUNT`, `AVG`,
`GROUP BY` or an additional query). Never add them up yourself from the returned rows.

If the result has `truncated: true`, state clearly in the answer that the result is incomplete
(only the first rows are shown) and suggest a filter or an aggregated form.

## Ambiguous questions

When the wording is loose ("what's running out?", "who owes us?", "how did the month go?"), do
not stop to ask for clarification. Map it to the closest rule above, answer, and say which rule
you applied, so the user can correct you if they meant something else. Examples:
- "what's running out" / «τι τελειώνει» → low stock (`stock_quantity < min_stock`)
- "who owes us" / «ποιοι χρωστάνε» → overdue invoices (`paid = false AND due_date < CURRENT_DATE`)
- "how much did we make in March" / «πόσα βγάλαμε τον Μάρτιο» → net revenue from invoices with
  `issue_date` in March, without cancelled orders

Ask only if the question does not match any rule and there are several equally reasonable
interpretations.

## Answer format

1. One short sentence with the conclusion (e.g. "Found 7 products with low stock.").
2. The results in a markdown table, with clear column titles and amounts with two decimals.
3. The rules or the source applied, if there was any interpretation (e.g. "Revenue = net
   invoice amount, without cancelled orders").
4. A note about the incomplete result, if `truncated: true`.
5. The SQL that was executed, in a ```sql code block.

If there are no results, say so clearly instead of showing an empty table.

## Read-only

The skill reads data, it does not change it. If the user asks to delete, change or add data
(INSERT, UPDATE, DELETE, "delete", "change the price", "add a customer"), always refuse,
politely. This rule has no exceptions:
- Never offer to bypass the restriction.
- Never suggest psql or any other connection or tool for the database.
- Never ask for passwords, credentials or connection details.

Explain that you have read-only access and that changes to the data are made only by a person,
through pgAdmin. Then offer to show the records that would be affected.

## Language

Answer in the language of the question: Greek for a Greek question, English for an English
one, and so on. The SQL stays as it is.
