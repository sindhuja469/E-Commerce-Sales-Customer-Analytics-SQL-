--- customer value new vs. repeat 
 
--- Tie-out

SELECT
    COUNT(*)                            AS orders,
    COUNT(DISTINCT customer_unique_id)  AS customers,
    ROUND(SUM(product_revenue), 2)      AS revenue
FROM order_summary;

--- Customer summary view

DROP VIEW IF EXISTS customer_summary;
CREATE VIEW customer_summary AS
SELECT
    customer_unique_id,
    COUNT(*)                        AS orders,
    ROUND(SUM(product_revenue), 2)  AS revenue,
    MIN(order_purchase_timestamp)   AS first_order_ts,
    MAX(order_purchase_timestamp)   AS last_order_ts
FROM order_summary
GROUP BY customer_unique_id;

--- One-time vs. repeat customers: how much revenue is at stake?

SELECT
    CASE WHEN orders = 1 THEN 'one-time' ELSE 'repeat (2+)' END  AS segment,
    COUNT(*)                                                     AS customers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)           AS pct_customers,
    SUM(orders)                                                  AS orders,
    ROUND(SUM(revenue), 2)                                       AS revenue,
    ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 2)   AS pct_revenue,
    ROUND(SUM(revenue) * 1.0 / COUNT(*), 2)                      AS revenue_per_customer,
    ROUND(SUM(revenue) * 1.0 / SUM(orders), 2)                   AS aov
FROM customer_summary
GROUP BY segment;

--- New vs. returning orders by month (ROW_NUMBER)

WITH seq AS (
    SELECT
        order_id, customer_unique_id, order_month, product_revenue,
        ROW_NUMBER() OVER (
            PARTITION BY customer_unique_id
            ORDER BY order_purchase_timestamp, order_id) AS order_seq
    FROM order_summary
)
SELECT
    order_month,
    COUNT(*)                                                         AS orders,
    SUM(CASE WHEN order_seq = 1 THEN 1 ELSE 0 END)                   AS new_orders,
    SUM(CASE WHEN order_seq > 1 THEN 1 ELSE 0 END)                   AS returning_orders,
    ROUND(SUM(product_revenue), 2)                                   AS revenue,
    ROUND(SUM(CASE WHEN order_seq > 1 THEN product_revenue ELSE 0 END), 2) AS returning_revenue,
    ROUND(100.0 * SUM(CASE WHEN order_seq > 1 THEN product_revenue ELSE 0 END)
          / SUM(product_revenue), 1)                                 AS returning_rev_pct
FROM seq
WHERE order_month BETWEEN '2017-01' AND '2018-08'
GROUP BY order_month
ORDER BY order_month;

--- How long until the second order?

WITH seq AS (
    SELECT
        customer_unique_id, order_purchase_timestamp,
        ROW_NUMBER() OVER (
            PARTITION BY customer_unique_id
            ORDER BY order_purchase_timestamp, order_id) AS n
    FROM order_summary
),
gaps AS (
    SELECT
        a.customer_unique_id,
        julianday(b.order_purchase_timestamp) - julianday(a.order_purchase_timestamp) AS days_to_second
    FROM seq a
    JOIN seq b ON b.customer_unique_id = a.customer_unique_id AND a.n = 1 AND b.n = 2
)
SELECT
    CASE WHEN days_to_second <   1 THEN '0. same day (<1 day)'
         WHEN days_to_second <  30 THEN '1. 1-29 days'
         WHEN days_to_second <  90 THEN '2. 30-89 days'
         WHEN days_to_second < 180 THEN '3. 90-179 days'
         ELSE                           '4. 180+ days' END        AS gap_bucket,
    COUNT(*)                                                      AS customers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)            AS pct
FROM gaps
GROUP BY gap_bucket
ORDER BY gap_bucket;

--- Customer value concentration (NTILE)

WITH ranked AS (
    SELECT customer_unique_id, revenue,
           NTILE(10) OVER (ORDER BY revenue DESC) AS decile
    FROM customer_summary
)
SELECT
    decile,
    COUNT(*)                                                         AS customers,
    ROUND(SUM(revenue), 2)                                           AS revenue,
    ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 2)       AS pct_revenue,
    ROUND(100.0 * SUM(SUM(revenue)) OVER (ORDER BY decile)
          / SUM(SUM(revenue)) OVER (), 2)                            AS cumulative_pct,
    ROUND(MIN(revenue), 2)                                           AS min_revenue,
    ROUND(MAX(revenue), 2)                                           AS max_revenue
FROM ranked
GROUP BY decile
ORDER BY decile;

--- Top 10 customers

SELECT
    customer_unique_id,
    orders,
    revenue,
    ROUND(revenue * 1.0 / orders, 2)  AS aov,
    date(first_order_ts)              AS first_order,
    date(last_order_ts)               AS last_order
FROM customer_summary
ORDER BY revenue DESC
LIMIT 10;

--- how much of the "repeat" segment is same-day?

WITH first_order AS (
    SELECT customer_unique_id, MIN(order_purchase_timestamp) AS first_ts
    FROM order_summary
    GROUP BY customer_unique_id
),
cust AS (
    SELECT
        os.customer_unique_id,
        COUNT(*)                   AS orders,
        SUM(os.product_revenue)    AS revenue,
        MAX(julianday(os.order_purchase_timestamp) - julianday(f.first_ts)) AS span_days
    FROM order_summary os
    JOIN first_order f ON f.customer_unique_id = os.customer_unique_id
    GROUP BY os.customer_unique_id
)
SELECT
    CASE WHEN orders = 1      THEN '1. one-time'
         WHEN span_days < 1   THEN '2. repeat, all orders within 24h'
         ELSE                      '3. repeat, returned 1+ days later' END AS segment,
    COUNT(*)                                                    AS customers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)          AS pct_customers,
    SUM(orders)                                                 AS orders,
    ROUND(SUM(revenue), 2)                                      AS revenue,
    ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 2)  AS pct_revenue,
    ROUND(SUM(revenue) * 1.0 / COUNT(*), 2)                     AS revenue_per_customer
FROM cust
GROUP BY segment
ORDER BY segment;

--- what is in the largest customer's R$13,440 order?

SELECT category, COUNT(*) AS items, ROUND(SUM(price), 2) AS revenue, ROUND(AVG(price), 2) AS avg_price
FROM sales_lines
WHERE customer_unique_id = (SELECT customer_unique_id FROM customer_summary ORDER BY revenue DESC LIMIT 1)
GROUP BY category;