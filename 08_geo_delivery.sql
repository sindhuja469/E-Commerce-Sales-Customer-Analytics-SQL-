--- State performance, delivery, and the freight question

--- Tie-out

SELECT COUNT(*) AS orders, ROUND(SUM(product_revenue), 2) AS revenue,
       COUNT(DISTINCT customer_state) AS states
FROM order_summary;

--- State performance

SELECT
    customer_state,
    COUNT(*)                                                           AS orders,
    COUNT(DISTINCT customer_unique_id)                                 AS customers,
    ROUND(SUM(product_revenue), 2)                                     AS revenue,
    ROUND(100.0 * SUM(product_revenue) / SUM(SUM(product_revenue)) OVER (), 2) AS pct_revenue,
    ROUND(100.0 * SUM(SUM(product_revenue)) OVER (
              ORDER BY SUM(product_revenue) DESC
              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
          / SUM(SUM(product_revenue)) OVER (), 2)                      AS cumulative_pct,
    ROUND(SUM(product_revenue) * 1.0 / COUNT(*), 2)                    AS aov,
    ROUND(100.0 * SUM(freight) / SUM(product_revenue), 1)              AS freight_pct,
    ROUND(SUM(freight) * 1.0 / COUNT(*), 2)                            AS avg_freight_per_order
FROM order_summary
GROUP BY customer_state
ORDER BY revenue DESC;

--- Regions

SELECT
    CASE WHEN customer_state IN ('SP','RJ','MG','ES') THEN 'Southeast'
         WHEN customer_state IN ('PR','SC','RS')      THEN 'South'
         WHEN customer_state IN ('DF','GO','MT','MS') THEN 'Central-West'
         WHEN customer_state IN ('BA','SE','AL','PE','PB','RN','CE','PI','MA') THEN 'Northeast'
         WHEN customer_state IN ('AM','PA','AC','RO','RR','AP','TO') THEN 'North'
         ELSE 'other' END                                              AS region,
    COUNT(*)                                                           AS orders,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)                 AS pct_orders,
    ROUND(SUM(product_revenue), 2)                                     AS revenue,
    ROUND(100.0 * SUM(product_revenue) / SUM(SUM(product_revenue)) OVER (), 2) AS pct_revenue,
    ROUND(SUM(product_revenue) * 1.0 / COUNT(*), 2)                    AS aov,
    ROUND(100.0 * SUM(freight) / SUM(product_revenue), 1)              AS freight_pct,
    ROUND(SUM(freight) * 1.0 / COUNT(*), 2)                            AS avg_freight_per_order
FROM order_summary
GROUP BY region
ORDER BY revenue DESC;

--- checking Delivery performance by state

WITH d AS (
    SELECT
        customer_state,
        julianday(order_delivered_customer_date) - julianday(order_purchase_timestamp)   AS delivery_days,
        julianday(order_estimated_delivery_date) - julianday(order_purchase_timestamp)   AS promised_days,
        CASE WHEN date(order_delivered_customer_date) > date(order_estimated_delivery_date)
             THEN 1 ELSE 0 END                                                           AS is_late
    FROM valid_orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_delivered_carrier_date  >= order_purchase_timestamp
      AND order_delivered_customer_date >= order_delivered_carrier_date
)
SELECT * FROM (
    SELECT 0 AS k, 'ALL' AS customer_state, COUNT(*) AS orders,
           ROUND(AVG(delivery_days), 1) AS avg_delivery_days,
           ROUND(AVG(promised_days), 1) AS avg_promised_days,
           ROUND(100.0 * SUM(is_late) / COUNT(*), 1) AS late_pct
    FROM d
    UNION ALL
    SELECT 1, customer_state, COUNT(*),
           ROUND(AVG(delivery_days), 1),
           ROUND(AVG(promised_days), 1),
           ROUND(100.0 * SUM(is_late) / COUNT(*), 1)
    FROM d
    GROUP BY customer_state
    HAVING COUNT(*) >= 100
)
ORDER BY k, avg_delivery_days DESC;

--- Does delivery get worse at demand peaks?

WITH d AS (
    SELECT
        order_month,
        julianday(order_delivered_customer_date) - julianday(order_purchase_timestamp) AS delivery_days,
        CASE WHEN date(order_delivered_customer_date) > date(order_estimated_delivery_date)
             THEN 1 ELSE 0 END AS is_late
    FROM valid_orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_delivered_carrier_date  >= order_purchase_timestamp
      AND order_delivered_customer_date >= order_delivered_carrier_date
      AND order_month BETWEEN '2017-01' AND '2018-08'
)
SELECT
    order_month,
    COUNT(*)                                    AS delivered_orders,
    ROUND(AVG(delivery_days), 1)                AS avg_delivery_days,
    ROUND(100.0 * SUM(is_late) / COUNT(*), 1)   AS late_pct
FROM d
GROUP BY order_month
ORDER BY order_month;

---  Is rising freight a geographic mix effect?

SELECT
    order_month,
    ROUND(100.0 * SUM(CASE WHEN customer_state =  'SP' THEN freight END)
          / SUM(CASE WHEN customer_state =  'SP' THEN product_revenue END), 1) AS sp_freight_pct,
    ROUND(100.0 * SUM(CASE WHEN customer_state <> 'SP' THEN freight END)
          / SUM(CASE WHEN customer_state <> 'SP' THEN product_revenue END), 1) AS other_freight_pct,
    ROUND(100.0 * SUM(CASE WHEN customer_state <> 'SP' THEN product_revenue ELSE 0 END)
          / SUM(product_revenue), 1)                                           AS other_share_of_revenue_pct
FROM order_summary
WHERE order_month BETWEEN '2017-01' AND '2018-08'
GROUP BY order_month
ORDER BY order_month;
