---- Monthly revenue, orders, AOV, and growth

---  Monthly KPIs with month-over-month growth
WITH monthly AS (
    SELECT
        order_month,
        COUNT(*)                            AS orders,
        COUNT(DISTINCT customer_unique_id)  AS customers,
        SUM(items)                          AS items_sold,
        ROUND(SUM(product_revenue), 2)      AS revenue,
        ROUND(SUM(freight), 2)              AS freight
    FROM order_summary
    WHERE order_month BETWEEN '2017-01' AND '2018-08'
    GROUP BY order_month
)
SELECT
    order_month,
    orders,
    customers,
    revenue,
    ROUND(revenue * 1.0 / orders, 2)                              AS aov,
    ROUND(items_sold * 1.0 / orders, 2)                           AS items_per_order,
    ROUND(100.0 * freight / revenue, 1)                           AS freight_pct_of_revenue,
    ROUND(revenue - LAG(revenue) OVER (ORDER BY order_month), 2)  AS rev_change,
    ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY order_month))
          / LAG(revenue) OVER (ORDER BY order_month), 1)          AS mom_growth_pct
FROM monthly
ORDER BY order_month;

--- Smoothed trend, cumulative revenue, and year-over-year
WITH monthly AS (
    SELECT
        order_month,
        COUNT(*)                       AS orders,
        ROUND(SUM(product_revenue), 2) AS revenue
    FROM order_summary
    WHERE order_month BETWEEN '2017-01' AND '2018-08'
    GROUP BY order_month
)
SELECT
    order_month,
    revenue,
    ROUND(AVG(revenue) OVER (
        ORDER BY order_month
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2)           AS revenue_3mo_avg,
    ROUND(SUM(revenue) OVER (
        ORDER BY order_month
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW), 2)   AS cumulative_revenue,
    ROUND(100.0 * (revenue - LAG(revenue, 12) OVER (ORDER BY order_month))
          / LAG(revenue, 12) OVER (ORDER BY order_month), 1)    AS yoy_growth_pct
FROM monthly
ORDER BY order_month;

--- What drove the November 2017 spike?
SELECT
    date(order_purchase_timestamp)  AS day,
    COUNT(*)                        AS orders,
    ROUND(SUM(product_revenue), 2)  AS revenue
FROM order_summary
WHERE order_month = '2017-11'
GROUP BY day
ORDER BY orders DESC
LIMIT 5;

--- check if growth driven by volume or order size?
WITH monthly AS (
    SELECT
        order_month,
        COUNT(*)                       AS orders,
        ROUND(SUM(product_revenue), 2) AS revenue
    FROM order_summary
    WHERE order_month BETWEEN '2017-01' AND '2018-08'
    GROUP BY order_month
)
SELECT
    CASE WHEN order_month < '2018-01' THEN '2017' ELSE '2018 (Jan-Aug)' END AS period,
    SUM(orders)                                    AS orders,
    ROUND(SUM(revenue), 2)                         AS revenue,
    ROUND(SUM(revenue) * 1.0 / SUM(orders), 2)     AS aov,
    ROUND(SUM(orders) * 1.0 / COUNT(*), 0)         AS avg_orders_per_month,
    ROUND(SUM(revenue) * 1.0 / COUNT(*), 2)        AS avg_revenue_per_month
FROM monthly
GROUP BY period;