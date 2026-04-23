-- =============================================================================
-- E-Commerce Sales Analytics — SQL Queries
-- Author: Ami Ba Mbengue
--
-- These queries mirror the analysis in /notebooks/analysis.ipynb, expressed in
-- SQL for data warehouse environments (PostgreSQL-flavored).
--
-- Assumes a single table `transactions` loaded from data/raw/online_retail_sample.csv
-- with columns:
--   InvoiceNo, StockCode, Description, Quantity, InvoiceDate,
--   UnitPrice, CustomerID, Country, Category, Revenue
-- =============================================================================


-- -----------------------------------------------------------------------------
-- 1. Headline metrics
-- -----------------------------------------------------------------------------
SELECT
    COUNT(DISTINCT invoice_no)        AS total_orders,
    COUNT(DISTINCT customer_id)       AS unique_customers,
    SUM(revenue)                      AS total_revenue,
    ROUND(SUM(revenue) / COUNT(DISTINCT invoice_no), 2) AS avg_order_value
FROM transactions
WHERE quantity > 0
  AND unit_price > 0;


-- -----------------------------------------------------------------------------
-- 2. Monthly revenue trend (seasonality analysis)
-- -----------------------------------------------------------------------------
SELECT
    TO_CHAR(invoice_date, 'YYYY-MM') AS month,
    COUNT(DISTINCT invoice_no)       AS orders,
    SUM(revenue)                     AS revenue,
    ROUND(SUM(revenue) / COUNT(DISTINCT invoice_no), 2) AS aov
FROM transactions
WHERE quantity > 0 AND unit_price > 0
GROUP BY TO_CHAR(invoice_date, 'YYYY-MM')
ORDER BY month;


-- -----------------------------------------------------------------------------
-- 3. Top 10 products by revenue
-- -----------------------------------------------------------------------------
SELECT
    description,
    category,
    SUM(quantity)  AS units_sold,
    SUM(revenue)   AS total_revenue
FROM transactions
WHERE quantity > 0 AND unit_price > 0
GROUP BY description, category
ORDER BY total_revenue DESC
LIMIT 10;


-- -----------------------------------------------------------------------------
-- 4. Revenue by country (top 10 markets)
-- -----------------------------------------------------------------------------
SELECT
    country,
    COUNT(DISTINCT customer_id) AS customers,
    COUNT(DISTINCT invoice_no)  AS orders,
    SUM(revenue)                AS revenue,
    ROUND(SUM(revenue) * 100.0 / SUM(SUM(revenue)) OVER (), 2) AS pct_of_total
FROM transactions
WHERE quantity > 0 AND unit_price > 0
GROUP BY country
ORDER BY revenue DESC
LIMIT 10;


-- -----------------------------------------------------------------------------
-- 5. Day of week performance
-- -----------------------------------------------------------------------------
SELECT
    TO_CHAR(invoice_date, 'Day') AS day_of_week,
    EXTRACT(DOW FROM invoice_date) AS dow_num,
    COUNT(DISTINCT invoice_no)   AS orders,
    SUM(revenue)                 AS revenue
FROM transactions
WHERE quantity > 0 AND unit_price > 0
GROUP BY TO_CHAR(invoice_date, 'Day'), EXTRACT(DOW FROM invoice_date)
ORDER BY dow_num;


-- -----------------------------------------------------------------------------
-- 6. RFM customer segmentation
--
-- Three CTEs:
--   customer_rfm    — compute raw Recency/Frequency/Monetary per customer
--   rfm_scored      — score each dimension 1–4 using NTILE
--   rfm_segmented   — map the total score to a business segment
-- -----------------------------------------------------------------------------
WITH
customer_rfm AS (
    SELECT
        customer_id,
        (CURRENT_DATE - MAX(invoice_date::date))  AS recency_days,
        COUNT(DISTINCT invoice_no)                AS frequency,
        SUM(revenue)                              AS monetary
    FROM transactions
    WHERE quantity > 0 AND unit_price > 0
    GROUP BY customer_id
),
rfm_scored AS (
    SELECT
        customer_id,
        recency_days,
        frequency,
        monetary,
        -- Lower recency = better, so we invert the ntile
        (5 - NTILE(4) OVER (ORDER BY recency_days ASC))  AS r_score,
        NTILE(4) OVER (ORDER BY frequency ASC)           AS f_score,
        NTILE(4) OVER (ORDER BY monetary ASC)            AS m_score
    FROM customer_rfm
),
rfm_segmented AS (
    SELECT
        *,
        (r_score + f_score + m_score) AS rfm_total,
        CASE
            WHEN (r_score + f_score + m_score) >= 10 THEN 'Champions'
            WHEN (r_score + f_score + m_score) >= 8  THEN 'Loyal'
            WHEN (r_score + f_score + m_score) >= 6  THEN 'Potential'
            WHEN (r_score + f_score + m_score) >= 4  THEN 'At Risk'
            ELSE 'Lost'
        END AS segment
    FROM rfm_scored
)
SELECT
    segment,
    COUNT(*)                                                                  AS customers,
    ROUND(AVG(recency_days), 1)                                               AS avg_recency_days,
    ROUND(AVG(frequency), 1)                                                  AS avg_orders,
    ROUND(SUM(monetary), 2)                                                   AS total_revenue,
    ROUND(SUM(monetary) * 100.0 / SUM(SUM(monetary)) OVER (), 2)              AS pct_of_revenue
FROM rfm_segmented
GROUP BY segment
ORDER BY total_revenue DESC;


-- -----------------------------------------------------------------------------
-- 7. Customer cohort analysis — first purchase month cohorts
-- -----------------------------------------------------------------------------
WITH
first_purchase AS (
    SELECT
        customer_id,
        DATE_TRUNC('month', MIN(invoice_date))::date AS cohort_month
    FROM transactions
    WHERE quantity > 0 AND unit_price > 0
    GROUP BY customer_id
),
cohort_revenue AS (
    SELECT
        fp.cohort_month,
        DATE_TRUNC('month', t.invoice_date)::date                   AS activity_month,
        COUNT(DISTINCT t.customer_id)                               AS active_customers,
        SUM(t.revenue)                                              AS revenue
    FROM transactions t
    JOIN first_purchase fp ON t.customer_id = fp.customer_id
    WHERE t.quantity > 0 AND t.unit_price > 0
    GROUP BY fp.cohort_month, DATE_TRUNC('month', t.invoice_date)::date
)
SELECT
    cohort_month,
    activity_month,
    active_customers,
    revenue,
    EXTRACT(YEAR FROM AGE(activity_month, cohort_month)) * 12
        + EXTRACT(MONTH FROM AGE(activity_month, cohort_month)) AS months_since_first_purchase
FROM cohort_revenue
ORDER BY cohort_month, activity_month;
