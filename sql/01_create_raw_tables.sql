-- in raw schema, save all data as is, without relational constraints, to be used as a source for transformations

CREATE SCHEMA IF NOT EXISTS raw;

CREATE TABLE IF NOT EXISTS raw.customers (
    customer_id       INTEGER,
    customer_name     VARCHAR(150),
    email             VARCHAR(255),
    country           VARCHAR(100),
    created_at        TIMESTAMP
);

CREATE TABLE IF NOT EXISTS raw.products (
    product_id        INTEGER,
    product_name      VARCHAR(150),
    category          VARCHAR(100),
    price             NUMERIC(12, 2)
);

CREATE TABLE IF NOT EXISTS raw.orders (
    order_id          INTEGER,
    customer_id       INTEGER,
    order_date        TIMESTAMP,
    status            VARCHAR(50)
);

CREATE TABLE IF NOT EXISTS raw.order_items (
    order_item_id     INTEGER,
    order_id          INTEGER,
    product_id        INTEGER,
    quantity          INTEGER,
    unit_price        NUMERIC(12, 2)
);

CREATE TABLE IF NOT EXISTS raw.payments (
    payment_id        INTEGER,
    order_id          INTEGER,
    payment_method    VARCHAR(50),
    amount            NUMERIC(12, 2),
    payment_status    VARCHAR(50)
);
