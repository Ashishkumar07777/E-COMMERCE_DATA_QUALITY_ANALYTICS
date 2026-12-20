CREATE DATABASE IF NOT EXISTS olist_ecommerce
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE olist_ecommerce;

DROP TABLE IF EXISTS data_quality_audit_log;
DROP TABLE IF EXISTS order_reviews;
DROP TABLE IF EXISTS order_payments;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS sellers;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS geolocation;

CREATE TABLE geolocation (
    geolocation_zip_code_prefix INT PRIMARY KEY,
    geolocation_lat             DECIMAL(10, 7),
    geolocation_lng             DECIMAL(10, 7),
    geolocation_city            VARCHAR(100),
    geolocation_state           CHAR(2)
);

CREATE TABLE customers (
    customer_id              VARCHAR(32) PRIMARY KEY,
    customer_unique_id       VARCHAR(32) NOT NULL,
    customer_zip_code_prefix INT,
    customer_city            VARCHAR(100),
    customer_state           CHAR(2),
    geolocation_lat          DECIMAL(10, 7),
    geolocation_lng          DECIMAL(10, 7),
    INDEX idx_cust_unique (customer_unique_id),
    INDEX idx_cust_state (customer_state)
);

CREATE TABLE sellers (
    seller_id              VARCHAR(32) PRIMARY KEY,
    seller_zip_code_prefix INT,
    seller_city            VARCHAR(100),
    seller_state           CHAR(2),
    geolocation_lat        DECIMAL(10, 7),
    geolocation_lng        DECIMAL(10, 7),
    INDEX idx_seller_state (seller_state)
);

CREATE TABLE products (
    product_id                    VARCHAR(32) PRIMARY KEY,
    product_category_name         VARCHAR(100),
    product_name_length           INT,
    product_description_length    INT,
    product_photos_qty            INT,
    product_weight_g              DECIMAL(10, 2),
    product_length_cm             DECIMAL(10, 2),
    product_height_cm             DECIMAL(10, 2),
    product_width_cm              DECIMAL(10, 2),
    product_category_name_english VARCHAR(100),
    INDEX idx_prod_cat_en (product_category_name_english)
);

CREATE TABLE orders (
    order_id                      VARCHAR(32) PRIMARY KEY,
    customer_id                   VARCHAR(32) NOT NULL,
    order_status                  VARCHAR(30) NOT NULL,
    order_purchase_timestamp      DATETIME NOT NULL,
    order_approved_at             DATETIME NULL,
    order_delivered_carrier_date  DATETIME NULL,
    order_delivered_customer_date DATETIME NULL,
    order_estimated_delivery_date DATETIME NULL,
    order_purchase_date           DATE NOT NULL,
    flag_missing_delivery_date    TINYINT(1) NOT NULL DEFAULT 0,
    flag_invalid_chronology       TINYINT(1) NOT NULL DEFAULT 0,
    expected_total                DECIMAL(12, 2),
    paid_total                    DECIMAL(12, 2),
    variance                      DECIMAL(12, 2),
    flag_payment_mismatch         TINYINT(1) NOT NULL DEFAULT 0,
    order_month                   CHAR(7),
    flag_incomplete_month         TINYINT(1) NOT NULL DEFAULT 0,
    actual_delivery_days          DECIMAL(8, 2),
    delivery_delay_days           DECIMAL(8, 2),
    is_late_delivery              TINYINT(1) NOT NULL DEFAULT 0,
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    INDEX idx_orders_status (order_status),
    INDEX idx_orders_purchase_date (order_purchase_date),
    INDEX idx_orders_month (order_month)
);

CREATE TABLE order_items (
    order_id            VARCHAR(32) NOT NULL,
    order_item_id       INT NOT NULL,
    product_id          VARCHAR(32) NOT NULL,
    seller_id           VARCHAR(32) NOT NULL,
    shipping_limit_date DATETIME,
    price               DECIMAL(10, 2) NOT NULL,
    freight_value       DECIMAL(10, 2) NOT NULL,
    total_item_value    DECIMAL(10, 2) NOT NULL,
    PRIMARY KEY (order_id, order_item_id),
    CONSTRAINT fk_items_order   FOREIGN KEY (order_id)   REFERENCES orders(order_id),
    CONSTRAINT fk_items_product FOREIGN KEY (product_id) REFERENCES products(product_id),
    CONSTRAINT fk_items_seller  FOREIGN KEY (seller_id)  REFERENCES sellers(seller_id),
    INDEX idx_items_product (product_id),
    INDEX idx_items_seller (seller_id)
);

CREATE TABLE order_payments (
    order_id             VARCHAR(32) NOT NULL,
    payment_sequential   INT NOT NULL,
    payment_type         VARCHAR(30) NOT NULL,
    payment_installments INT NOT NULL,
    payment_value        DECIMAL(10, 2) NOT NULL,
    PRIMARY KEY (order_id, payment_sequential),
    CONSTRAINT fk_payments_order FOREIGN KEY (order_id) REFERENCES orders(order_id),
    INDEX idx_payment_type (payment_type)
);

CREATE TABLE order_reviews (
    review_id               VARCHAR(32) NOT NULL,
    order_id                VARCHAR(32) PRIMARY KEY,
    review_score            INT NOT NULL,
    review_comment_title    TEXT NULL,
    review_comment_message  TEXT NULL,
    review_creation_date    DATETIME NULL,
    review_answer_timestamp DATETIME NULL,
    CONSTRAINT fk_reviews_order FOREIGN KEY (order_id) REFERENCES orders(order_id),
    INDEX idx_review_score (review_score)
);

CREATE TABLE data_quality_audit_log (
    audit_id      INT AUTO_INCREMENT PRIMARY KEY,
    Issue         VARCHAR(150),
    `Table`       VARCHAR(100),
    Affected_Rows INT,
    Details       TEXT
);