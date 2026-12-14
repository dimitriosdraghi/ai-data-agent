-- Σχήμα βάσης δεδομένων (PostgreSQL)

CREATE TABLE customers (
    id          SERIAL PRIMARY KEY,
    name        VARCHAR(255) NOT NULL,
    vat_number  VARCHAR(20)  UNIQUE,
    city        VARCHAR(100),
    email       VARCHAR(255)
);

CREATE TABLE products (
    id              SERIAL PRIMARY KEY,
    name            VARCHAR(255)   NOT NULL,
    category        VARCHAR(100),
    price           NUMERIC(12, 2) NOT NULL,
    stock_quantity  INTEGER        NOT NULL DEFAULT 0,
    min_stock       INTEGER        NOT NULL DEFAULT 0
);

CREATE TABLE orders (
    id           SERIAL PRIMARY KEY,
    customer_id  INTEGER     NOT NULL REFERENCES customers (id),
    order_date   DATE        NOT NULL DEFAULT CURRENT_DATE,
    status       VARCHAR(50) NOT NULL
);

CREATE TABLE order_items (
    id          SERIAL PRIMARY KEY,
    order_id    INTEGER        NOT NULL REFERENCES orders (id),
    product_id  INTEGER        NOT NULL REFERENCES products (id),
    quantity    INTEGER        NOT NULL,
    unit_price  NUMERIC(12, 2) NOT NULL
);

CREATE TABLE invoices (
    id          SERIAL PRIMARY KEY,
    order_id    INTEGER        NOT NULL REFERENCES orders (id),
    amount      NUMERIC(12, 2) NOT NULL,
    vat_amount  NUMERIC(12, 2) NOT NULL,
    issue_date  DATE           NOT NULL,
    due_date    DATE,
    paid        BOOLEAN        NOT NULL DEFAULT FALSE
);
