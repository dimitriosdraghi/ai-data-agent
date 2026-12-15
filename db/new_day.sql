-- Simulates one business day in the ERP database.
-- Run manually in pgAdmin as postgres. All changes are applied in a single transaction.
-- A short summary is printed in the pgAdmin Messages tab at the end.

-- The file is saved as UTF-8. This keeps the Greek text correct in psql on Windows.
SET client_encoding = 'UTF8';

BEGIN;

DO $$
DECLARE
    v_order_count  integer := 3 + floor(random() * 3)::integer;  -- 3 to 5 orders
    v_line_count   integer;
    v_customer_id  integer;
    v_order_id     integer;
    v_product      record;
    v_quantity     integer;
    v_amount       numeric(12, 2);
    v_restock      record;
    v_new_stock    integer;
    -- Summary values.
    v_order_ids    integer[] := '{}';
    v_lines_total  integer := 0;
    v_units_total  integer := 0;
    v_paid_ids     text;
BEGIN
    -- 1. New orders, order lines and invoices.
    -- Orders are created one at a time and stock is decreased right after each line,
    -- so a later order never sells more than what remains in stock.
    FOR i IN 1..v_order_count LOOP
        -- Pick a random existing customer.
        SELECT id INTO v_customer_id
        FROM customers
        ORDER BY random()
        LIMIT 1;

        EXIT WHEN v_customer_id IS NULL;  -- no customers in the database

        INSERT INTO orders (customer_id, order_date, status)
        VALUES (v_customer_id, CURRENT_DATE, 'pending')
        RETURNING id INTO v_order_id;

        -- 1 to 4 distinct random products that are in stock.
        v_line_count := 1 + floor(random() * 4)::integer;

        FOR v_product IN
            SELECT id, price, stock_quantity
            FROM products
            WHERE stock_quantity > 0
            ORDER BY random()
            LIMIT v_line_count
        LOOP
            -- Quantity 1 to 5, capped at the available stock.
            v_quantity := LEAST(1 + floor(random() * 5)::integer, v_product.stock_quantity);

            INSERT INTO order_items (order_id, product_id, quantity, unit_price)
            VALUES (v_order_id, v_product.id, v_quantity, v_product.price);

            UPDATE products
            SET stock_quantity = GREATEST(stock_quantity - v_quantity, 0)
            WHERE id = v_product.id;

            v_lines_total := v_lines_total + 1;
            v_units_total := v_units_total + v_quantity;
        END LOOP;

        -- Invoice amount is the sum of the order's lines.
        SELECT SUM(quantity * unit_price) INTO v_amount
        FROM order_items
        WHERE order_id = v_order_id;

        -- No product left in stock: remove the empty order and stop creating orders.
        IF v_amount IS NULL THEN
            DELETE FROM orders WHERE id = v_order_id;
            EXIT;
        END IF;

        INSERT INTO invoices (order_id, amount, vat_amount, issue_date, due_date, paid)
        VALUES (v_order_id, v_amount, ROUND(v_amount * 0.24, 2),
                CURRENT_DATE, CURRENT_DATE + 30, false);

        v_order_ids := v_order_ids || v_order_id;
    END LOOP;

    -- 2. Payments: mark 1 or 2 of the oldest unpaid invoices as paid.
    WITH paid_now AS (
        UPDATE invoices
        SET paid = true
        WHERE id IN (
            SELECT id
            FROM invoices
            WHERE paid = false
            ORDER BY issue_date, id
            LIMIT 1 + floor(random() * 2)::integer
        )
        RETURNING id
    )
    SELECT string_agg(id::text, ', ' ORDER BY id) INTO v_paid_ids
    FROM paid_now;

    -- 3. Restock: the product with the largest shortage below min_stock
    --    is restocked to twice its min_stock.
    SELECT id, name, stock_quantity INTO v_restock
    FROM products
    WHERE stock_quantity < min_stock
    ORDER BY min_stock - stock_quantity DESC, id
    LIMIT 1;

    IF v_restock.id IS NOT NULL THEN
        UPDATE products
        SET stock_quantity = 2 * min_stock
        WHERE id = v_restock.id
        RETURNING stock_quantity INTO v_new_stock;
    END IF;

    -- 4. Summary, shown in the pgAdmin Messages tab.
    RAISE NOTICE 'Σύνοψη ημέρας %', to_char(CURRENT_DATE, 'DD/MM/YYYY');
    RAISE NOTICE 'Νέες παραγγελίες: % (ids: %)',
        cardinality(v_order_ids),
        COALESCE(NULLIF(array_to_string(v_order_ids, ', '), ''), 'καμία');
    RAISE NOTICE 'Γραμμές παραγγελιών: %, συνολικά τεμάχια: %', v_lines_total, v_units_total;
    RAISE NOTICE 'Τιμολόγια που εξοφλήθηκαν: %', COALESCE(v_paid_ids, 'κανένα');
    IF v_restock.id IS NOT NULL THEN
        RAISE NOTICE 'Αναπλήρωση αποθέματος: %, % -> %',
            v_restock.name, v_restock.stock_quantity, v_new_stock;
    ELSE
        RAISE NOTICE 'Αναπλήρωση αποθέματος: καμία';
    END IF;
END $$;

COMMIT;
