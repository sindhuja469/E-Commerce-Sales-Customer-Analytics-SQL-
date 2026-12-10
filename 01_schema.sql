
--- creating tables and load data from csv files into these tables

CREATE TABLE customers (
    customer_id              TEXT PRIMARY KEY,   -- one per ORDER, not per person
    customer_unique_id       TEXT NOT NULL,      -- the real customer
    customer_zip_code_prefix TEXT,
    customer_city            TEXT,
    customer_state           TEXT
);

CREATE TABLE orders (
    order_id                       TEXT PRIMARY KEY,
    customer_id                    TEXT,
    order_status                   TEXT,
    order_purchase_timestamp       TEXT,
    order_approved_at              TEXT,
    order_delivered_carrier_date   TEXT,
    order_delivered_customer_date  TEXT,
    order_estimated_delivery_date  TEXT,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE products (
    product_id                 TEXT PRIMARY KEY,
    product_category_name      TEXT,
    product_name_lenght        INTEGER,
    product_description_lenght INTEGER,
    product_photos_qty         INTEGER,
    product_weight_g           INTEGER,
    product_length_cm          INTEGER,
    product_height_cm          INTEGER,
    product_width_cm           INTEGER
);

CREATE TABLE category_translation (
    product_category_name         TEXT PRIMARY KEY,
    product_category_name_english TEXT
);

CREATE TABLE sellers (
    seller_id              TEXT PRIMARY KEY,
    seller_zip_code_prefix TEXT,
    seller_city            TEXT,
    seller_state           TEXT
);

CREATE TABLE order_items (
    order_id            TEXT,
    order_item_id       INTEGER,
    product_id          TEXT,
    seller_id           TEXT,
    shipping_limit_date TEXT,
    price               REAL,
    freight_value       REAL,
    PRIMARY KEY (order_id, order_item_id),
    FOREIGN KEY (order_id)   REFERENCES orders(order_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id),
    FOREIGN KEY (seller_id)  REFERENCES sellers(seller_id)
);

CREATE TABLE order_payments (
    order_id             TEXT,
    payment_sequential   INTEGER,
    payment_type         TEXT,
    payment_installments INTEGER,
    payment_value        REAL,
    PRIMARY KEY (order_id, payment_sequential),
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

--- after loading data, Fixing empty strings

UPDATE orders SET order_approved_at             = NULL WHERE order_approved_at = '';
UPDATE orders SET order_delivered_carrier_date  = NULL WHERE order_delivered_carrier_date = '';
UPDATE orders SET order_delivered_customer_date = NULL WHERE order_delivered_customer_date = '';

UPDATE products SET product_category_name      = NULL WHERE product_category_name = '';
UPDATE products SET product_name_lenght        = NULL WHERE product_name_lenght = '';
UPDATE products SET product_description_lenght = NULL WHERE product_description_lenght = '';
UPDATE products SET product_photos_qty         = NULL WHERE product_photos_qty = '';
UPDATE products SET product_weight_g           = NULL WHERE product_weight_g = '';
UPDATE products SET product_length_cm          = NULL WHERE product_length_cm = '';
UPDATE products SET product_height_cm          = NULL WHERE product_height_cm = '';
UPDATE products SET product_width_cm           = NULL WHERE product_width_cm = '';

--- Verifying row counts

SELECT 'customers' AS tbl, COUNT(*) AS n FROM customers
UNION ALL SELECT 'orders',               COUNT(*) FROM orders
UNION ALL SELECT 'order_items',          COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments',       COUNT(*) FROM order_payments
UNION ALL SELECT 'products',             COUNT(*) FROM products
UNION ALL SELECT 'sellers',              COUNT(*) FROM sellers
UNION ALL SELECT 'category_translation', COUNT(*) FROM category_translation;

--- Sanity check on dates and NULLs

SELECT order_id, order_purchase_timestamp, order_delivered_customer_date
FROM orders
LIMIT 3;

SELECT COUNT(*) AS null_delivery_dates
FROM orders
WHERE order_delivered_customer_date IS NULL;

