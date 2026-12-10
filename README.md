# E-Commerce Sales & Customer Analytics (SQL)

SQL analysis of the Olist Brazilian e-commerce dataset (99K orders, 2016-2018) in SQLite.

## Business questions
Revenue trend and growth drivers; category performance; customer value and repeat behavior;
RFM segmentation; geographic, delivery and freight performance; recommendations.

## Data and cleaning rules
- Source: Olist Brazilian E-Commerce Public Dataset (Kaggle). 7 tables loaded; reviews and geolocation not used.
- Valid order = status not canceled/unavailable (98,207 orders; 98,199 with items).
- Revenue = SUM(price) in BRL (R$13.49M); freight tracked separately (R$2.24M); AOV R$137.42.
- Customer = customer_unique_id (customer_id is per order: 99,441 IDs vs 94,983 valid customers).
- Trend scope: 2017-01 to 2018-08 (2016 and 2018-09/10 are sparse; 2016-11 has no orders).
- Delivery KPIs exclude orders with impossible timestamps (189 flagged) and missing dates.
- Joins aggregated to order level first (naive items-to-payments join overstated payments by 27%).

## Key findings
(paste Step 3-7 blocks)

## Recommendations
(paste ranked table from Step 8)

## Limitations
Descriptive analysis; no causal claims. No channel, seller-distance or review data used.
Category and state shifts on a marketplace may reflect seller mix. Thresholds in RFM are design choices.

## Repo structure
sql/01_schema.sql, 02_quality_audit.sql, 03_views.sql, 04_monthly_kpis.sql, 05_categories.sql,
06_customers.sql, 07_rfm.sql, 08_geo_delivery.sql | screenshots/ | README.md
