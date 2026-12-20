USE olist_ecommerce;

CREATE OR REPLACE VIEW vw_dim_customers AS
SELECT
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    customer_state,
    geolocation_lat,
    geolocation_lng
FROM customers;

CREATE OR REPLACE VIEW vw_dim_products AS
SELECT
    product_id,
    product_category_name_english AS category_english,
    product_category_name         AS category_portuguese,
    product_name_length,
    product_description_length,
    product_photos_qty,
    product_weight_g,
    product_length_cm,
    product_height_cm,
    product_width_cm
FROM products;

CREATE OR REPLACE VIEW vw_dim_sellers AS
SELECT
    seller_id,
    seller_zip_code_prefix,
    seller_city,
    seller_state,
    geolocation_lat,
    geolocation_lng
FROM sellers;

CREATE OR REPLACE VIEW vw_fact_orders AS
SELECT
    o.order_id,
    o.customer_id,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_purchase_date,
    o.order_month,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    o.actual_delivery_days,
    o.delivery_delay_days,
    o.is_late_delivery,
    o.expected_total,
    o.paid_total,
    o.variance,
    o.flag_missing_delivery_date,
    o.flag_invalid_chronology,
    o.flag_payment_mismatch,
    o.flag_incomplete_month,
    r.review_score,
    CASE WHEN r.review_score = 1 THEN 1 ELSE 0 END AS is_one_star_review
FROM orders o
LEFT JOIN order_reviews r ON o.order_id = r.order_id;

CREATE OR REPLACE VIEW vw_fact_order_items AS
SELECT
    oi.order_id,
    oi.order_item_id,
    oi.product_id,
    oi.seller_id,
    oi.shipping_limit_date,
    oi.price,
    oi.freight_value,
    oi.total_item_value,
    ROUND(oi.freight_value / NULLIF(oi.price, 0), 4) AS freight_to_price_ratio
FROM order_items oi;

CREATE OR REPLACE VIEW vw_fact_payments AS
SELECT
    order_id,
    payment_sequential,
    payment_type,
    payment_installments,
    payment_value
FROM order_payments;