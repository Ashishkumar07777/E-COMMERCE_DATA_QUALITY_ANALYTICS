-- [QUERY: 01_monthly_sales_trend]
-- Monthly GMV, Orders, AOV, and MoM Growth % (Delivered Orders, Complete Months Highlighted)
WITH monthly_metrics AS (
    SELECT
        o.order_month,
        MAX(o.flag_incomplete_month) AS is_incomplete_month,
        COUNT(DISTINCT o.order_id) AS total_orders,
        ROUND(SUM(oi.total_item_value), 2) AS gmv,
        ROUND(SUM(oi.price), 2) AS item_revenue,
        ROUND(SUM(oi.freight_value), 2) AS freight_revenue,
        ROUND(SUM(oi.total_item_value) / COUNT(DISTINCT o.order_id), 2) AS aov
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.order_month
)
SELECT
    order_month,
    is_incomplete_month,
    total_orders,
    gmv,
    aov,
    ROUND(
        100.0 * (gmv - LAG(gmv) OVER (ORDER BY order_month))
        / NULLIF(LAG(gmv) OVER (ORDER BY order_month), 0),
        2
    ) AS mom_gmv_growth_pct
FROM monthly_metrics
ORDER BY order_month;

-- [QUERY: 02_order_status_funnel]
-- Order Status Breakdown & Revenue Impact (Canceled / Unavailable Investigation)
SELECT
    o.order_status,
    COUNT(DISTINCT o.order_id) AS order_count,
    ROUND(100.0 * COUNT(DISTINCT o.order_id) / SUM(COUNT(DISTINCT o.order_id)) OVER (), 2) AS pct_of_orders,
    ROUND(COALESCE(SUM(oi.total_item_value), 0), 2) AS associated_gmv
FROM orders o
LEFT JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY o.order_status
ORDER BY order_count DESC;

-- [QUERY: 03_customer_repeat_rate]
-- True Repeat Customer Rate (using customer_unique_id instead of per-order customer_id)
WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count,
        ROUND(SUM(oi.total_item_value), 2) AS customer_ltv
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT
    CASE WHEN order_count = 1 THEN 'One-Time Customer' ELSE 'Repeat Customer (2+ Orders)' END AS customer_segment,
    COUNT(*) AS customer_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_customers,
    ROUND(SUM(customer_ltv), 2) AS total_gmv,
    ROUND(100.0 * SUM(customer_ltv) / SUM(SUM(customer_ltv)) OVER (), 2) AS pct_gmv,
    ROUND(AVG(customer_ltv), 2) AS avg_ltv
FROM customer_orders
GROUP BY customer_segment;

-- [QUERY: 04_top_categories_performance]
-- Top 15 Product Categories by GMV, Volume, Freight Ratio & Review Score
SELECT
    p.product_category_name_english AS category,
    COUNT(DISTINCT oi.order_id) AS orders,
    COUNT(*) AS units_sold,
    ROUND(SUM(oi.price), 2) AS item_revenue,
    ROUND(SUM(oi.freight_value), 2) AS freight_revenue,
    ROUND(100.0 * SUM(oi.freight_value) / NULLIF(SUM(oi.price), 0), 2) AS freight_to_price_pct,
    ROUND(AVG(r.review_score), 2) AS avg_review_score
FROM order_items oi
JOIN orders o ON oi.order_id = o.order_id
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN order_reviews r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.product_category_name_english
ORDER BY item_revenue DESC
LIMIT 15;

-- [QUERY: 05_delivery_delay_vs_reviews]
-- Unusual Pattern Investigation: How Delivery Delays Impact Customer Review Scores
SELECT
    CASE
        WHEN o.delivery_delay_days <= -5 THEN '1. Early (5+ days early)'
        WHEN o.delivery_delay_days <= 0  THEN '2. On Time (0 to 4 days early)'
        WHEN o.delivery_delay_days <= 5  THEN '3. Slightly Late (1-5 days)'
        WHEN o.delivery_delay_days <= 15 THEN '4. Late (6-15 days)'
        ELSE '5. Severely Late (15+ days)'
    END AS delivery_bucket,
    COUNT(DISTINCT o.order_id) AS delivered_orders,
    ROUND(100.0 * COUNT(DISTINCT o.order_id) / SUM(COUNT(DISTINCT o.order_id)) OVER (), 2) AS pct_orders,
    ROUND(AVG(o.actual_delivery_days), 1) AS avg_total_delivery_days,
    ROUND(AVG(r.review_score), 2) AS avg_review_score,
    ROUND(100.0 * AVG(CASE WHEN r.review_score = 1 THEN 1.0 ELSE 0.0 END), 2) AS one_star_rate_pct
FROM orders o
JOIN order_reviews r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.flag_missing_delivery_date = 0
GROUP BY delivery_bucket
ORDER BY delivery_bucket;

-- [QUERY: 06_state_logistics_bottlenecks]
-- State-Level Delivery Time, Late Rate, and Freight-to-Price Ratio
SELECT
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS orders,
    ROUND(SUM(oi.total_item_value), 2) AS gmv,
    ROUND(AVG(o.actual_delivery_days), 1) AS avg_delivery_days,
    ROUND(100.0 * AVG(o.is_late_delivery), 2) AS late_delivery_pct,
    ROUND(100.0 * SUM(oi.freight_value) / NULLIF(SUM(oi.price), 0), 2) AS freight_pct_of_price,
    ROUND(AVG(r.review_score), 2) AS avg_review_score
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
LEFT JOIN order_reviews r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.flag_missing_delivery_date = 0
GROUP BY c.customer_state
HAVING orders >= 100
ORDER BY avg_delivery_days DESC;

-- [QUERY: 07_seller_pareto_concentration]
-- Seller Revenue Concentration (Top 10% Sellers vs. Rest of Marketplace)
WITH seller_sales AS (
    SELECT
        oi.seller_id,
        ROUND(SUM(oi.price), 2) AS seller_revenue,
        COUNT(DISTINCT oi.order_id) AS orders_fulfilled
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY oi.seller_id
),
ranked_sellers AS (
    SELECT
        seller_id,
        seller_revenue,
        orders_fulfilled,
        NTILE(10) OVER (ORDER BY seller_revenue DESC) AS revenue_decile
    FROM seller_sales
)
SELECT
    CASE WHEN revenue_decile = 1 THEN 'Top 10% Sellers' ELSE 'Remaining 90% Sellers' END AS seller_tier,
    COUNT(*) AS seller_count,
    ROUND(SUM(seller_revenue), 2) AS total_revenue,
    ROUND(100.0 * SUM(seller_revenue) / SUM(SUM(seller_revenue)) OVER (), 2) AS pct_of_revenue,
    SUM(orders_fulfilled) AS total_orders_fulfilled
FROM ranked_sellers
GROUP BY seller_tier;

-- [QUERY: 08_payment_behavior_and_aov]
-- Payment Method Split & Installment Behavior
SELECT
    p.payment_type,
    COUNT(DISTINCT p.order_id) AS orders,
    ROUND(100.0 * COUNT(DISTINCT p.order_id) / SUM(COUNT(DISTINCT p.order_id)) OVER (), 2) AS pct_orders,
    ROUND(SUM(p.payment_value), 2) AS total_paid,
    ROUND(AVG(p.payment_value), 2) AS avg_payment_value,
    ROUND(AVG(p.payment_installments), 1) AS avg_installments
FROM order_payments p
JOIN orders o ON p.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.payment_type
ORDER BY total_paid DESC;

-- [QUERY: 09_data_quality_anomaly_summary]
-- Audited Data Quality & Anomaly Flags Summary
SELECT
    COUNT(*) AS total_orders,
    SUM(flag_missing_delivery_date) AS delivered_missing_timestamp,
    SUM(flag_invalid_chronology) AS invalid_timestamp_chronology,
    SUM(flag_payment_mismatch) AS payment_mismatch_orders,
    SUM(flag_incomplete_month) AS incomplete_boundary_month_orders
FROM orders;