-- ============================================================
-- E-Commerce Revenue & Customer Intelligence Platform
-- Step 5: KPI Layer
-- ============================================================

-- ─────────────────────────────────────────
-- REVENUE METRICS
-- ─────────────────────────────────────────

-- 1. Total Revenue (all time)
SELECT ROUND(SUM(payment_value)::NUMERIC, 2) AS total_revenue
FROM payments
WHERE payment_value > 0;

-- 2. Monthly Revenue
SELECT
    DATE_TRUNC('month', o.order_purchase_timestamp) AS month,
    ROUND(SUM(p.payment_value)::NUMERIC, 2)         AS monthly_revenue,
    COUNT(DISTINCT o.order_id)                       AS total_orders
FROM orders o
JOIN payments p ON o.order_id = p.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY 1
ORDER BY 1;

-- 3. Average Order Value (AOV)
SELECT
    ROUND(SUM(p.payment_value) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value
FROM orders o
JOIN payments p ON o.order_id = p.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable');

-- 4. Month-over-Month Revenue Growth %
WITH monthly AS (
    SELECT
        DATE_TRUNC('month', o.order_purchase_timestamp) AS month,
        SUM(p.payment_value)                            AS revenue
    FROM orders o
    JOIN payments p ON o.order_id = p.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY 1
)
SELECT
    month,
    ROUND(revenue::NUMERIC, 2)                                              AS revenue,
    ROUND(
        (revenue - LAG(revenue) OVER (ORDER BY month))
        / NULLIF(LAG(revenue) OVER (ORDER BY month), 0) * 100, 2
    )                                                                        AS mom_growth_pct
FROM monthly
ORDER BY month;

-- ─────────────────────────────────────────
-- CUSTOMER METRICS
-- ─────────────────────────────────────────

-- 5. Total Unique Customers
SELECT COUNT(DISTINCT customer_unique_id) AS total_customers
FROM customers;

-- 6. Repeat Customers (more than 1 order)
WITH customer_orders AS (
    SELECT c.customer_unique_id, COUNT(o.order_id) AS order_count
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY c.customer_unique_id
)
SELECT
    COUNT(*)                                                     AS total_customers,
    COUNT(*) FILTER (WHERE order_count > 1)                      AS repeat_customers,
    ROUND(COUNT(*) FILTER (WHERE order_count > 1) * 100.0 / COUNT(*), 2) AS repeat_rate_pct
FROM customer_orders;

-- 7. Cohort Retention Rate (monthly)
WITH first_purchase AS (
    SELECT
        c.customer_unique_id,
        DATE_TRUNC('month', MIN(o.order_purchase_timestamp)) AS cohort_month
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
),
all_purchases AS (
    SELECT
        c.customer_unique_id,
        DATE_TRUNC('month', o.order_purchase_timestamp) AS purchase_month
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
),
cohort_data AS (
    SELECT
        fp.cohort_month,
        ap.purchase_month,
        COUNT(DISTINCT fp.customer_unique_id) AS customers
    FROM first_purchase fp
    JOIN all_purchases ap ON fp.customer_unique_id = ap.customer_unique_id
    GROUP BY fp.cohort_month, ap.purchase_month
)
SELECT
    cohort_month,
    purchase_month,
    customers,
    EXTRACT(MONTH FROM AGE(purchase_month, cohort_month)) AS months_since_acquisition
FROM cohort_data
ORDER BY cohort_month, purchase_month;

-- ─────────────────────────────────────────
-- PRODUCT METRICS
-- ─────────────────────────────────────────

-- 8. Top 10 Products by Revenue
SELECT
    oi.product_id,
    COALESCE(t.product_category_name_english, p.product_category_name) AS category,
    ROUND(SUM(oi.price)::NUMERIC, 2)    AS total_revenue,
    COUNT(DISTINCT oi.order_id)          AS total_orders
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation t ON p.product_category_name = t.product_category_name
GROUP BY 1, 2
ORDER BY total_revenue DESC
LIMIT 10;

-- 9. Worst 10 Products by Revenue
SELECT
    oi.product_id,
    COALESCE(t.product_category_name_english, p.product_category_name) AS category,
    ROUND(SUM(oi.price)::NUMERIC, 2)    AS total_revenue,
    COUNT(DISTINCT oi.order_id)          AS total_orders
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation t ON p.product_category_name = t.product_category_name
GROUP BY 1, 2
ORDER BY total_revenue ASC
LIMIT 10;

-- 10. Revenue by Category
SELECT
    COALESCE(t.product_category_name_english, p.product_category_name) AS category,
    ROUND(SUM(oi.price)::NUMERIC, 2)                                    AS total_revenue,
    COUNT(DISTINCT oi.order_id)                                          AS total_orders,
    ROUND(SUM(oi.price) * 100.0 / SUM(SUM(oi.price)) OVER (), 2)       AS revenue_share_pct
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation t ON p.product_category_name = t.product_category_name
GROUP BY 1
ORDER BY total_revenue DESC;

-- ─────────────────────────────────────────
-- OPERATIONS METRICS
-- ─────────────────────────────────────────

-- 11. Average Delivery Time (days)
SELECT
    ROUND(AVG(
        EXTRACT(EPOCH FROM (order_delivered_customer_date - order_purchase_timestamp)) / 86400
    )::NUMERIC, 2) AS avg_delivery_days
FROM orders
WHERE order_delivered_customer_date IS NOT NULL
  AND order_purchase_timestamp IS NOT NULL;

-- 12. Late Deliveries
SELECT
    COUNT(*)                                                         AS total_delivered,
    COUNT(*) FILTER (WHERE order_delivered_customer_date > order_estimated_delivery_date) AS late_deliveries,
    ROUND(
        COUNT(*) FILTER (WHERE order_delivered_customer_date > order_estimated_delivery_date) * 100.0
        / COUNT(*), 2
    )                                                                AS late_delivery_pct
FROM orders
WHERE order_delivered_customer_date IS NOT NULL;

-- 13. Cancellation Rate
SELECT
    COUNT(*)                                                    AS total_orders,
    COUNT(*) FILTER (WHERE order_status = 'canceled')           AS canceled_orders,
    ROUND(
        COUNT(*) FILTER (WHERE order_status = 'canceled') * 100.0 / COUNT(*), 2
    )                                                           AS cancellation_rate_pct
FROM orders;

-- 14. Average Review Score by Category
SELECT
    COALESCE(t.product_category_name_english, p.product_category_name) AS category,
    ROUND(AVG(r.review_score)::NUMERIC, 2)                             AS avg_review_score,
    COUNT(r.review_id)                                                  AS total_reviews
FROM reviews r
JOIN orders o ON r.order_id = o.order_id
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation t ON p.product_category_name = t.product_category_name
GROUP BY 1
ORDER BY avg_review_score DESC;

-- ─────────────────────────────────────────
-- GEOGRAPHIC METRICS
-- ─────────────────────────────────────────

-- 15. Revenue by State
SELECT
    c.customer_state,
    ROUND(SUM(p.payment_value)::NUMERIC, 2)    AS total_revenue,
    COUNT(DISTINCT o.order_id)                  AS total_orders,
    COUNT(DISTINCT c.customer_unique_id)        AS unique_customers
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN payments p ON o.order_id = p.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY c.customer_state
ORDER BY total_revenue DESC;
