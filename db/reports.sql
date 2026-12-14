-- Report 1: products below minimum stock
SELECT name, stock_quantity, min_stock
FROM products
WHERE stock_quantity < min_stock
ORDER BY stock_quantity;

-- Report 2: top 5 customers by net revenue
SELECT c.name, SUM(i.amount) AS total_net
FROM customers c
JOIN orders o   ON o.customer_id = c.id
JOIN invoices i ON i.order_id = o.id
GROUP BY c.name
ORDER BY total_net DESC
LIMIT 5;

-- Report 3: unpaid invoices overdue by more than 30 days (as of 2026-12-10)
SELECT c.name, i.id AS invoice_id, i.due_date, i.amount + i.vat_amount AS total
FROM invoices i
JOIN orders o    ON o.id = i.order_id
JOIN customers c ON c.id = o.customer_id
WHERE i.paid = FALSE
  AND i.due_date < DATE '2026-12-10' - 30
ORDER BY i.due_date;