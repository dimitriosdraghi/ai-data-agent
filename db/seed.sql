-- Test data for db/schema.sql (PostgreSQL)
-- Empties the tables and restarts the ids, so the data is the same on every run.

-- The file is saved as UTF-8. This keeps the Greek names correct in psql on Windows.
SET client_encoding = 'UTF8';

BEGIN;

TRUNCATE invoices, order_items, orders, products, customers RESTART IDENTITY CASCADE;

-- Customers (1-3 are the large customers)
INSERT INTO customers (name, vat_number, city, email) VALUES
    ('Σούπερ Μάρκετ Αιγαίο Α.Ε.',          '801234567', 'Αθήνα',        'info@aigaio-market.example.com'),
    ('Εστιατόρια Γεύσεις Ο.Ε.',           '802345671', 'Θεσσαλονίκη',  'orders@gefseis.example.com'),
    ('Café Πλατεία Ε.Π.Ε.',               '803456712', 'Πάτρα',        'contact@cafe-plateia.example.com'),
    ('Μίνι Μάρκετ Η Γωνιά',               '804567123', 'Λάρισα',       'gonia@example.com'),
    ('Καφετέρια Ακρογιαλιά',              '805671234', 'Βόλος',        'akrogiali@example.com'),
    ('Ταβέρνα Ο Θανάσης',                 '806712345', 'Ιωάννινα',     'thanasis.taverna@example.com'),
    ('Λογιστικό Γραφείο Παπαδόπουλος',    '807123456', 'Αθήνα',        'grafeio@papadopoulos.example.com'),
    ('Μίνι Μάρκετ Καλημέρα',              '808234561', 'Ηράκλειο',     'kalimera.market@example.com'),
    ('Καφέ Μπιστρό Αστέρι',               '809345612', 'Χανιά',        'asteri.bistro@example.com'),
    ('Εστιατόριο Το Λιμάνι',              '810456123', 'Καλαμάτα',     'limani@example.com'),
    ('Δικηγορικό Γραφείο Νικολάου',       '811561234', 'Θεσσαλονίκη',  'nikolaou.law@example.com'),
    ('Μίνι Μάρκετ Νέα Αγορά',             '812612345', 'Ρόδος',        'nea.agora@example.com'),
    ('Καφετέρια Ουράνιο Τόξο',            '813723456', 'Σέρρες',       'ouranio.toxo@example.com'),
    ('Ψητοπωλείο Η Σούβλα',               '814834561', 'Καβάλα',       'souvla@example.com'),
    ('Τεχνικό Γραφείο Δομή',              '815945612', 'Πάτρα',        'domi.tech@example.com'),
    ('Καφέ Ανατολή',                      '816156123', 'Λάρισα',       'anatoli.cafe@example.com'),
    ('Μίνι Μάρκετ Φρέσκο',                '817267234', 'Αθήνα',        'fresko@example.com'),
    ('Εστιατόριο Μεσόγειος',              '818378345', 'Ηράκλειο',     'mesogeios@example.com'),
    ('Ασφαλιστικό Γραφείο Ασπίδα',        '819489456', 'Βόλος',        'aspida@example.com'),
    ('Καφετέρια Το Στέκι',                '820591567', 'Ιωάννινα',     'steki@example.com');

-- Products (5 categories x 6). Products 2, 9, 16, 25, 29 have stock below min_stock.
INSERT INTO products (name, category, price, stock_quantity, min_stock) VALUES
    ('Καφές espresso blend 1kg',           'καφές',             18.50, 140, 40),
    ('Καφές φίλτρου 1kg',                  'καφές',             14.20,  12, 30),
    ('Ελληνικός καφές 500g',               'καφές',              7.80, 210, 50),
    ('Στιγμιαίος καφές 200g',              'καφές',              6.90,  95, 30),
    ('Κάψουλες espresso (50 τεμ.)',        'καφές',             16.00,  60, 20),
    ('Καφές decaf 500g',                   'καφές',             11.40,  35, 10),
    ('Νερό 0,5L (κιβώτιο 24)',             'ποτά',               4.80, 320, 80),
    ('Αναψυκτικό cola 330ml (κιβώτιο 24)', 'ποτά',              13.90, 150, 40),
    ('Χυμός πορτοκάλι 1L (κιβώτιο 12)',    'ποτά',              15.60,  18, 25),
    ('Μπίρα 330ml (κιβώτιο 24)',           'ποτά',              22.80, 110, 30),
    ('Κρασί λευκό 750ml',                  'ποτά',               6.50,  85, 24),
    ('Ανθρακούχο νερό 330ml (κιβώτιο 24)', 'ποτά',               9.60,  70, 20),
    ('Ζάχαρη 1kg',                         'τρόφιμα',            1.20, 400, 100),
    ('Γάλα εβαπορέ 410g (κιβώτιο 24)',     'τρόφιμα',           24.00,  90, 20),
    ('Ελαιόλαδο έξτρα παρθένο 5L',         'τρόφιμα',           42.00,  45, 15),
    ('Αλεύρι για όλες τις χρήσεις 1kg',    'τρόφιμα',            0.95,  25, 60),
    ('Ζυμαρικά σπαγγέτι 500g',             'τρόφιμα',            1.10, 260, 80),
    ('Ντομάτα πασσάτα 500g',               'τρόφιμα',            1.35, 180, 50),
    ('Ποτήρια χάρτινα 8oz (1000 τεμ.)',    'αναλώσιμα',         38.00,  55, 15),
    ('Καπάκια ποτηριών 8oz (1000 τεμ.)',   'αναλώσιμα',         19.50,  60, 15),
    ('Καλαμάκια χάρτινα (500 τεμ.)',       'αναλώσιμα',          8.40, 120, 30),
    ('Χαρτοπετσέτες (κιβώτιο 3000)',       'αναλώσιμα',         21.00,  75, 20),
    ('Σακούλες take away (500 τεμ.)',      'αναλώσιμα',         16.80,  48, 15),
    ('Χαρτί Α4 (κιβώτιο 5 δεσμίδες)',      'αναλώσιμα',         24.50,  65, 20),
    ('Απορρυπαντικό πιάτων 4L',            'είδη καθαρισμού',    7.20,   9, 25),
    ('Χλωρίνη 4L',                         'είδη καθαρισμού',    3.90, 140, 40),
    ('Καθαριστικό δαπέδου 4L',             'είδη καθαρισμού',    6.80,  95, 30),
    ('Υγρό κρεμοσάπουνο 4L',               'είδη καθαρισμού',    9.50,  70, 20),
    ('Γάντια νιτριλίου (100 τεμ.)',        'είδη καθαρισμού',    6.20,  14, 40),
    ('Ρολό κουζίνας (κιβώτιο 12)',         'είδη καθαρισμού',   15.40,  80, 25);

-- Orders: 120, spread evenly from 2025-12-01 to 2026-11-30.
-- About 40% go to customers 1-3, the rest are shared among customers 4-20.
INSERT INTO orders (customer_id, order_date, status)
SELECT customer_id,
       order_date,
       CASE
           WHEN g % 15 = 7                      THEN 'cancelled'
           WHEN order_date >= DATE '2026-11-20' THEN 'pending'
           WHEN order_date >= DATE '2026-11-05' THEN 'shipped'
           ELSE 'delivered'
       END
FROM (
    SELECT g,
           CASE WHEN g % 10 < 4 THEN g % 3 + 1
                ELSE 4 + (g * 7) % 17
           END AS customer_id,
           DATE '2025-12-01' + ((g - 1) * 364 / 119) AS order_date
    FROM generate_series(1, 120) AS g
) AS x
ORDER BY g;

-- Order lines: 1-5 per order, with different products in each order.
-- Customers 1-3 buy triple quantities.
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.id,
       p.id,
       (1 + (o.id * 3 + s * 5) % 8) * CASE WHEN o.customer_id <= 3 THEN 3 ELSE 1 END,
       p.price
FROM orders AS o
CROSS JOIN LATERAL generate_series(1, 1 + (o.id * 7) % 5) AS s
JOIN products AS p ON p.id = 1 + (o.id * 11 + s * 7) % 30
ORDER BY o.id, s;

-- Invoices: one for each order that is not cancelled.
-- amount = net amount from order_items, vat_amount = 24% of amount, due 30 days after issue.
-- Unpaid: orders 62, 68, 75, 81, 88, 93, 96 (overdue by more than 30 days)
-- and every invoice issued from 2026-11-01 onwards.
INSERT INTO invoices (order_id, amount, vat_amount, issue_date, due_date, paid)
SELECT o.id,
       t.net,
       ROUND(t.net * 0.24, 2),
       o.order_date,
       o.order_date + 30,
       CASE
           WHEN o.id IN (62, 68, 75, 81, 88, 93, 96) THEN FALSE
           WHEN o.order_date >= DATE '2026-11-01'    THEN FALSE
           ELSE TRUE
       END
FROM orders AS o
JOIN (
    SELECT order_id, SUM(quantity * unit_price) AS net
    FROM order_items
    GROUP BY order_id
) AS t ON t.order_id = o.id
WHERE o.status <> 'cancelled'
ORDER BY o.id;

COMMIT;
