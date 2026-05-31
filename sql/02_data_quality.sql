-- ============================================================
-- E-Commerce Revenue & Customer Intelligence Platform
-- Step 4: Data Quality Analysis
-- ============================================================

-- ─────────────────────────────────────────
-- 1. NULL / MISSING VALUE CHECKS
-- ─────────────────────────────────────────

-- Orders: missing timestamps
SELECT
    COUNT(*)                                                        AS total_orders,
    COUNT(*) FILTER (WHERE order_approved_at IS NULL)               AS missing_approved_at,
    COUNT(*) FILTER (WHERE order_delivered_carrier_date IS NULL)    AS missing_carrier_date,
    COUNT(*) FILTER (WHERE order_delivered_customer_date IS NULL)   AS missing_customer_date,
    COUNT(*) FILTER (WHERE order_estimated_delivery_date IS NULL)   AS missing_estimated_date,
    COUNT(*) FILTER (WHERE customer_id IS NULL)                     AS missing_customer_id
FROM orders;

-- Products: missing category or dimensions
SELECT
    COUNT(*)                                                            AS total_products,
    COUNT(*) FILTER (WHERE product_category_name IS NULL)              AS missing_category,
    COUNT(*) FILTER (WHERE product_weight_g IS NULL)                   AS missing_weight,
    COUNT(*) FILTER (WHERE product_length_cm IS NULL
                        OR product_height_cm IS NULL
                        OR product_width_cm IS NULL)                   AS missing_dimensions
FROM products;

-- Payments: missing or zero payment
SELECT
    COUNT(*)                                                    AS total_payments,
    COUNT(*) FILTER (WHERE payment_value IS NULL)               AS missing_value,
    COUNT(*) FILTER (WHERE payment_value <= 0)                  AS zero_or_negative_payment,
    COUNT(*) FILTER (WHERE payment_type IS NULL)                AS missing_type
FROM payments;

-- Reviews: missing scores
SELECT
    COUNT(*)                                                    AS total_reviews,
    COUNT(*) FILTER (WHERE review_score IS NULL)                AS missing_score,
    COUNT(*) FILTER (WHERE review_score NOT BETWEEN 1 AND 5)   AS invalid_score
FROM reviews;

-- ─────────────────────────────────────────
-- 2. DUPLICATE RECORD CHECKS
-- ─────────────────────────────────────────

-- Duplicate customers (same unique_id appearing more than once)
SELECT customer_unique_id, COUNT(*) AS occurrences
FROM customers
GROUP BY customer_unique_id
HAVING COUNT(*) > 1
ORDER BY occurrences DESC
LIMIT 20;

-- Duplicate orders
SELECT order_id, COUNT(*) AS occurrences
FROM orders
GROUP BY order_id
HAVING COUNT(*) > 1;

-- Duplicate reviews per order
SELECT order_id, COUNT(*) AS review_count
FROM reviews
GROUP BY order_id
HAVING COUNT(*) > 1
ORDER BY review_count DESC
LIMIT 20;

-- ─────────────────────────────────────────
-- 3. INVALID / ANOMALOUS DATA
-- ─────────────────────────────────────────

-- Future purchase timestamps (data entry error)
SELECT COUNT(*) AS future_orders
FROM orders
WHERE order_purchase_timestamp > NOW();

-- Orders delivered BEFORE they were purchased
SELECT COUNT(*) AS delivered_before_purchase
FROM orders
WHERE order_delivered_customer_date < order_purchase_timestamp;

-- Delivery date AFTER estimated delivery (late deliveries)
SELECT COUNT(*) AS late_deliveries
FROM orders
WHERE order_delivered_customer_date > order_estimated_delivery_date
  AND order_delivered_customer_date IS NOT NULL;

-- Negative payment values
SELECT * FROM payments WHERE payment_value < 0;

-- Payments with 0 installments (invalid)
SELECT COUNT(*) AS zero_installments
FROM payments
WHERE payment_installments = 0;

-- Orders with status = 'delivered' but no delivery date
SELECT COUNT(*) AS missing_delivery_date
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NULL;

-- ─────────────────────────────────────────
-- 4. REFERENTIAL INTEGRITY CHECKS
-- ─────────────────────────────────────────

-- Order items referencing non-existent orders
SELECT COUNT(*) AS orphan_order_items
FROM order_items oi
LEFT JOIN orders o ON oi.order_id = o.order_id
WHERE o.order_id IS NULL;

-- Order items referencing non-existent products
SELECT COUNT(*) AS orphan_products
FROM order_items oi
LEFT JOIN products p ON oi.product_id = p.product_id
WHERE p.product_id IS NULL;

-- Orders referencing non-existent customers
SELECT COUNT(*) AS orphan_customers
FROM orders o
LEFT JOIN customers c ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL;

-- ─────────────────────────────────────────
-- 5. DATA QUALITY SUMMARY REPORT VIEW
-- ─────────────────────────────────────────

CREATE OR REPLACE VIEW vw_data_quality_summary AS
SELECT
    'orders'                AS table_name,
    'missing_approved_at'   AS check_name,
    COUNT(*) FILTER (WHERE order_approved_at IS NULL) AS issue_count,
    COUNT(*) AS total_records,
    ROUND(
        COUNT(*) FILTER (WHERE order_approved_at IS NULL) * 100.0 / COUNT(*), 2
    ) AS pct_affected
FROM orders
UNION ALL
SELECT
    'payments',
    'negative_payment_value',
    COUNT(*) FILTER (WHERE payment_value < 0),
    COUNT(*),
    ROUND(COUNT(*) FILTER (WHERE payment_value < 0) * 100.0 / COUNT(*), 2)
FROM payments
UNION ALL
SELECT
    'products',
    'missing_category',
    COUNT(*) FILTER (WHERE product_category_name IS NULL),
    COUNT(*),
    ROUND(COUNT(*) FILTER (WHERE product_category_name IS NULL) * 100.0 / COUNT(*), 2)
FROM products
UNION ALL
SELECT
    'reviews',
    'invalid_score',
    COUNT(*) FILTER (WHERE review_score NOT BETWEEN 1 AND 5),
    COUNT(*),
    ROUND(COUNT(*) FILTER (WHERE review_score NOT BETWEEN 1 AND 5) * 100.0 / COUNT(*), 2)
FROM reviews;

SELECT * FROM vw_data_quality_summary ORDER BY pct_affected DESC;
