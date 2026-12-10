
--- Product and category performance
---- 

Tie-out check (run first)
SELECT ROUND(SUM(price), 2) AS in_scope_revenue
FROM sales_lines
WHERE order_month BETWEEN '2017-01' AND '2018-08';

--- Category revenue ranking with Pareto (cumulative share)
WITH cat AS (
    SELECT
        category,
        COUNT(DISTINCT order_id)  AS orders,
        COUNT(*)                  AS items_sold,
        ROUND(SUM(price), 2)      AS revenue,
        ROUND(AVG(price), 2)      AS avg_item_price
    FROM sales_lines
    WHERE order_month BETWEEN '2017-01' AND '2018-08'
    GROUP BY category
)
SELECT
    RANK() OVER (ORDER BY revenue DESC)  AS rev_rank,
    category,
    orders,
    items_sold,
    revenue,
    avg_item_price,
    ROUND(100.0 * revenue / SUM(revenue) OVER (), 2)  AS pct_of_revenue,
    ROUND(100.0 * SUM(revenue) OVER (
              ORDER BY revenue DESC
              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
          / SUM(revenue) OVER (), 2)                  AS cumulative_pct
FROM cat
ORDER BY revenue DESC;

---  Volume vs. value: are the top categories premium or high-turnover?
WITH cat AS (
    SELECT
        category,
        COUNT(DISTINCT order_id)  AS orders,
        ROUND(SUM(price), 2)      AS revenue,
        ROUND(AVG(price), 2)      AS avg_item_price
    FROM sales_lines
    WHERE order_month BETWEEN '2017-01' AND '2018-08'
    GROUP BY category
),
ranked AS (
    SELECT
        category, orders, revenue, avg_item_price,
        RANK() OVER (ORDER BY orders  DESC) AS volume_rank,
        RANK() OVER (ORDER BY revenue DESC) AS revenue_rank
    FROM cat
)
SELECT
    category, orders, revenue, avg_item_price,
    volume_rank,
    revenue_rank,
    volume_rank - revenue_rank AS rank_gap
FROM ranked
WHERE revenue_rank <= 15
ORDER BY revenue_rank;

--- Which categories are gaining or losing share? (Jan–Aug 2017 vs Jan–Aug 2018)
WITH cat AS (
    SELECT
        category,
        SUM(CASE WHEN order_month BETWEEN '2017-01' AND '2017-08' THEN price ELSE 0 END) AS rev_2017,
        SUM(CASE WHEN order_month BETWEEN '2018-01' AND '2018-08' THEN price ELSE 0 END) AS rev_2018
    FROM sales_lines
    GROUP BY category
),
shares AS (
    SELECT
        category, rev_2017, rev_2018,
        100.0 * rev_2017 / SUM(rev_2017) OVER () AS share_2017,
        100.0 * rev_2018 / SUM(rev_2018) OVER () AS share_2018
    FROM cat
)
SELECT
    category,
    ROUND(rev_2017, 2)                                   AS rev_2017,
    ROUND(rev_2018, 2)                                   AS rev_2018,
    ROUND(100.0 * (rev_2018 - rev_2017) / rev_2017, 1)   AS growth_pct,
    ROUND(share_2017, 2)                                 AS share_2017,
    ROUND(share_2018, 2)                                 AS share_2018,
    ROUND(share_2018 - share_2017, 2)                    AS share_shift_pp
FROM shares
WHERE rev_2017 >= 20000
ORDER BY growth_pct;

--- Top 3 products inside each of the top 5 categories
WITH prod AS (
    SELECT
        category,
        product_id,
        COUNT(*)              AS units,
        ROUND(SUM(price), 2)  AS revenue
    FROM sales_lines
    WHERE order_month BETWEEN '2017-01' AND '2018-08'
    GROUP BY category, product_id
),
ranked AS (
    SELECT
        category, product_id, units, revenue,
        ROW_NUMBER() OVER (PARTITION BY category ORDER BY revenue DESC)  AS rank_in_cat,
        ROUND(100.0 * revenue / SUM(revenue) OVER (PARTITION BY category), 1) AS pct_of_category,
        SUM(revenue) OVER (PARTITION BY category)                        AS category_revenue
    FROM prod
),
top_cats AS (
    SELECT category
    FROM prod
    GROUP BY category
    ORDER BY SUM(revenue) DESC
    LIMIT 5
)
SELECT
    category, rank_in_cat, product_id, units, revenue, pct_of_category
FROM ranked
WHERE rank_in_cat <= 3
  AND category IN (SELECT category FROM top_cats)
ORDER BY category_revenue DESC, rank_in_cat;

--- Top 3 products inside each of the top 5 categories 

WITH prod AS (
    SELECT
        category,
        product_id,
        COUNT(*)              AS units,
        ROUND(SUM(price), 2)  AS revenue
    FROM sales_lines
    WHERE order_month BETWEEN '2017-01' AND '2018-08'
    GROUP BY category, product_id
),
ranked AS (
    SELECT
        category, product_id, units, revenue,
        ROW_NUMBER() OVER (PARTITION BY category ORDER BY revenue DESC)  AS rank_in_cat,
        ROUND(100.0 * revenue / SUM(revenue) OVER (PARTITION BY category), 1) AS pct_of_category,
        SUM(revenue) OVER (PARTITION BY category)                        AS category_revenue
    FROM prod
),
top_cats AS (
    SELECT category
    FROM prod
    GROUP BY category
    ORDER BY SUM(revenue) DESC
    LIMIT 5
)
SELECT
    category, rank_in_cat, product_id, units, revenue, pct_of_category
FROM ranked
WHERE rank_in_cat <= 3
  AND category IN (SELECT category FROM top_cats)
ORDER BY category_revenue DESC, rank_in_cat;

--- decline or one-off spike?

SELECT
    order_month,
    ROUND(100.0 * SUM(CASE WHEN category = 'cool_stuff'    THEN price ELSE 0 END) / SUM(price), 2) AS cool_stuff_pct,
    ROUND(100.0 * SUM(CASE WHEN category = 'watches_gifts' THEN price ELSE 0 END) / SUM(price), 2) AS watches_gifts_pct,
    ROUND(100.0 * SUM(CASE WHEN category = 'health_beauty' THEN price ELSE 0 END) / SUM(price), 2) AS health_beauty_pct
FROM sales_lines
WHERE order_month BETWEEN '2017-01' AND '2018-08'
GROUP BY order_month
ORDER BY order_month;