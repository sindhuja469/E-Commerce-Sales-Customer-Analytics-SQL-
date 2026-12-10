--- Building the clean layer & verifying 

-- Fill the two missing translations
INSERT OR IGNORE INTO category_translation VALUES
  ('pc_gamer', 'pc_gamer'),
  ('portateis_cozinha_e_preparadores_de_alimentos', 'portable_kitchen_food_preparers');

-- Valid orders, with the real customer ID and a month key
DROP VIEW IF EXISTS valid_orders;
CREATE VIEW valid_orders AS
SELECT
    o.order_id,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    c.customer_unique_id,
    c.customer_state,
    c.customer_city,
    strftime('%Y-%m', o.order_purchase_timestamp) AS order_month
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.order_status NOT IN ('canceled', 'unavailable');

-- 3. Line-level sales with English category names
DROP VIEW IF EXISTS sales_lines;
CREATE VIEW sales_lines AS
SELECT
    vo.order_id,
    vo.customer_unique_id,
    vo.customer_state,
    vo.order_month,
    vo.order_purchase_timestamp,
    oi.order_item_id,
    oi.product_id,
    oi.seller_id,
    oi.price,
    oi.freight_value,
    COALESCE(t.product_category_name_english,
             p.product_category_name,
             'unknown') AS category
FROM valid_orders vo
JOIN order_items oi        ON oi.order_id = vo.order_id
LEFT JOIN products p       ON p.product_id = oi.product_id
LEFT JOIN category_translation t
                           ON t.product_category_name = p.product_category_name;

-- One row per order (aggregated BEFORE any further joins, so no fan-out)
DROP VIEW IF EXISTS order_summary;
CREATE VIEW order_summary AS
SELECT
    order_id,
    customer_unique_id,
    customer_state,
    order_month,
    order_purchase_timestamp,
    COUNT(*)                     AS items,
    SUM(price)                   AS product_revenue,
    SUM(freight_value)           AS freight,
    SUM(price + freight_value)   AS gross_order_value
FROM sales_lines
GROUP BY order_id, customer_unique_id, customer_state,
         order_month, order_purchase_timestamp;
		 
--- Verifying it worked
--  Translation table should now have 73 rows
SELECT COUNT(*) AS translation_rows FROM category_translation;

--  Valid orders: expect 98,207 (99,441 - 625 - 609)
SELECT COUNT(*) AS valid_orders FROM valid_orders;

-- Valid orders that have at least one item: expect 98,199
--    (derived from your audit: 98,666 orders with items, minus 461 canceled
--     and 6 unavailable orders that still had items)
SELECT COUNT(*) AS valid_orders_with_items FROM order_summary;

-- Fan-out guard: both numbers must be identical, diff = 0
SELECT
    ROUND((SELECT SUM(price) FROM sales_lines), 2)            AS from_lines,
    ROUND((SELECT SUM(product_revenue) FROM order_summary), 2) AS from_orders,
    ROUND((SELECT SUM(price) FROM sales_lines)
        - (SELECT SUM(product_revenue) FROM order_summary), 2) AS diff;

-- Baseline totals for your README
SELECT
    COUNT(*)                          AS orders,
    ROUND(SUM(product_revenue), 2)    AS product_revenue_brl,
    ROUND(SUM(freight), 2)            AS freight_brl,
    ROUND(AVG(product_revenue), 2)    AS avg_order_value_brl
FROM order_summary;

-- The months that got cut off in your screenshot
SELECT strftime('%Y-%m', order_purchase_timestamp) AS month, COUNT(*) AS orders
FROM orders
WHERE strftime('%Y-%m', order_purchase_timestamp) >= '2018-06'
GROUP BY month
ORDER BY month;