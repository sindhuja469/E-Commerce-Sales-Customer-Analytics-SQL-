--- RFM Segmentation

--- Building the scoring view

DROP VIEW IF EXISTS rfm_scores;
CREATE VIEW rfm_scores AS
WITH base AS (
    SELECT
        cs.customer_unique_id,
        CAST(julianday(s.snapshot_date) - julianday(cs.last_order_ts) AS INTEGER) AS recency_days,
        cs.orders   AS frequency,
        cs.revenue  AS monetary
    FROM customer_summary cs
    CROSS JOIN (SELECT date(MAX(order_purchase_timestamp), '+1 day') AS snapshot_date
                FROM order_summary) s
),
scored AS (
    SELECT
        *,
        NTILE(5) OVER (ORDER BY recency_days DESC, customer_unique_id)          AS r_score,
        CASE WHEN frequency >= 3 THEN 3
             WHEN frequency  = 2 THEN 2
             ELSE 1 END                                                          AS f_score,
        MIN(5, 1 + CAST(5 * PERCENT_RANK() OVER (ORDER BY monetary) AS INTEGER)) AS m_score
    FROM base
)
SELECT
    *,
    CASE
        WHEN f_score >= 2 AND r_score >= 4 THEN '1 Champions'
        WHEN f_score >= 2                  THEN '2 Loyal'
        WHEN r_score >= 4 AND m_score >= 4 THEN '3 New high-value'
        WHEN r_score >= 4                  THEN '4 New standard'
        WHEN m_score >= 4                  THEN '5 Lapsing high-value'
        ELSE                                    '6 Lapsed standard'
    END AS segment
FROM scored;

--- Sanity-checking the scores

SELECT 'R' AS score_type, r_score AS score, COUNT(*) AS customers,
       MIN(recency_days) AS min_value, MAX(recency_days) AS max_value
FROM rfm_scores GROUP BY r_score
UNION ALL
SELECT 'F', f_score, COUNT(*), MIN(frequency), MAX(frequency)
FROM rfm_scores GROUP BY f_score
UNION ALL
SELECT 'M', m_score, COUNT(*), ROUND(MIN(monetary), 2), ROUND(MAX(monetary), 2)
FROM rfm_scores GROUP BY m_score
ORDER BY 1, 2;

--- Segment summary

SELECT
    segment,
    COUNT(*)                                                         AS customers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)               AS pct_customers,
    ROUND(SUM(monetary), 2)                                          AS revenue,
    ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 2)     AS pct_revenue,
    ROUND(AVG(monetary), 2)                                          AS avg_spend,
    ROUND(AVG(frequency), 2)                                         AS avg_orders,
    ROUND(AVG(recency_days), 0)                                      AS avg_recency_days
FROM rfm_scores
GROUP BY segment
ORDER BY segment;
