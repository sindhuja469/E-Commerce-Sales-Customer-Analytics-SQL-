--- Data quality audit 
---- Order status breakdown

SELECT
    order_status,
    COUNT(*) AS orders,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_orders
FROM orders
GROUP BY order_status
ORDER BY orders DESC;
--- The customer ID trap

SELECT
    COUNT(*)                           AS rows_in_customers,
    COUNT(DISTINCT customer_id)        AS distinct_customer_id,
    COUNT(DISTINCT customer_unique_id) AS distinct_real_customers
FROM customers;


--- 

WITH per_person AS (
    SELECT c.customer_unique_id, COUNT(DISTINCT o.order_id) AS orders
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
)
SELECT
    orders AS orders_placed,
    COUNT(*) AS customers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_customers
FROM per_person
GROUP BY orders
ORDER BY orders;

--- NULL audit on orders
SELECT
    order_status,
    COUNT(*)                                                           AS orders,
    SUM(CASE WHEN order_approved_at             IS NULL THEN 1 ELSE 0 END) AS null_approved,
    SUM(CASE WHEN order_delivered_carrier_date  IS NULL THEN 1 ELSE 0 END) AS null_carrier_date,
    SUM(CASE WHEN order_delivered_customer_date IS NULL THEN 1 ELSE 0 END) AS null_delivered_date
FROM orders
GROUP BY order_status
ORDER BY orders DESC;
----
SELECT
    COUNT(*)                                                         AS products,
    SUM(CASE WHEN product_category_name IS NULL THEN 1 ELSE 0 END)   AS null_category,
    SUM(CASE WHEN product_weight_g      IS NULL THEN 1 ELSE 0 END)   AS null_weight
FROM products;

----- 
-- Categories with no English translation
SELECT DISTINCT p.product_category_name
FROM products p
LEFT JOIN category_translation t
       ON t.product_category_name = p.product_category_name
WHERE p.product_category_name IS NOT NULL
  AND t.product_category_name IS NULL;
---

SELECT
    (SELECT COUNT(*) FROM orders
      WHERE order_id NOT IN (SELECT order_id FROM order_items))     AS orders_without_items,
    (SELECT COUNT(*) FROM orders
      WHERE order_id NOT IN (SELECT order_id FROM order_payments))  AS orders_without_payment,
    (SELECT COUNT(*) FROM order_payments WHERE payment_value = 0)   AS zero_value_payments;

-- Which statuses are the orders-without-items? 
SELECT o.order_status, COUNT(*) AS orders
FROM orders o
LEFT JOIN order_items oi ON oi.order_id = o.order_id
WHERE oi.order_id IS NULL
GROUP BY o.order_status
ORDER BY orders DESC;

--- Payment vs. item reconciliation
WITH items AS (
    SELECT order_id, ROUND(SUM(price + freight_value), 2) AS items_total
    FROM order_items
    GROUP BY order_id
),
paid AS (
    SELECT order_id, ROUND(SUM(payment_value), 2) AS paid_total
    FROM order_payments
    GROUP BY order_id
)
SELECT
    COUNT(*)                                                           AS orders_compared,
    SUM(CASE WHEN ABS(i.items_total - p.paid_total) <= 0.01 THEN 1 ELSE 0 END) AS exact_match,
    SUM(CASE WHEN ABS(i.items_total - p.paid_total) >  1.00 THEN 1 ELSE 0 END) AS off_by_more_than_1,
    ROUND(SUM(i.items_total), 2)                                       AS total_items_value,
    ROUND(SUM(p.paid_total), 2)                                        AS total_paid_value
FROM items i
JOIN paid  p ON p.order_id = i.order_id;

--- The join fan-out trap
SELECT
    (SELECT ROUND(SUM(payment_value), 2) FROM order_payments)    AS correct_total_payments,
    ROUND(SUM(p.payment_value), 2)                               AS inflated_total_after_join
FROM order_items oi
JOIN order_payments p ON p.order_id = oi.order_id;

--- Dates and completeness
SELECT
    MIN(order_purchase_timestamp) AS first_order,
    MAX(order_purchase_timestamp) AS last_order
FROM orders;
SELECT
    strftime('%Y-%m', order_purchase_timestamp) AS month,
    COUNT(*) AS orders
FROM orders
GROUP BY month
ORDER BY month;

--- checking for logically impossible timestamps:
SELECT
    SUM(CASE WHEN order_approved_at < order_purchase_timestamp THEN 1 ELSE 0 END)                  AS approved_before_purchase,
    SUM(CASE WHEN order_delivered_carrier_date < order_purchase_timestamp THEN 1 ELSE 0 END)       AS carrier_before_purchase,
    SUM(CASE WHEN order_delivered_customer_date < order_delivered_carrier_date THEN 1 ELSE 0 END)  AS delivered_before_carrier
FROM orders;

