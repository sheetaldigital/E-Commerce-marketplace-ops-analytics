CREATE DATABASE IF NOT EXISTS marketplace_ops;
USE marketplace_ops;

CREATE TABLE IF NOT EXISTS customers (
    customer_id VARCHAR(64) PRIMARY KEY,
    customer_unique_id VARCHAR(64),
    customer_zip_code_prefix VARCHAR(20),
    customer_city VARCHAR(100),
    customer_state VARCHAR(20)
);

CREATE TABLE IF NOT EXISTS sellers (
    seller_id VARCHAR(64) PRIMARY KEY,
    seller_zip_code_prefix VARCHAR(20),
    seller_city VARCHAR(100),
    seller_state VARCHAR(20)
);

CREATE TABLE IF NOT EXISTS orders (
    order_id VARCHAR(64) PRIMARY KEY,
    customer_id VARCHAR(64),
    order_status VARCHAR(32),
    order_purchase_timestamp VARCHAR(32),
    order_approved_at VARCHAR(32),
    order_delivered_carrier_date VARCHAR(32),
    order_delivered_customer_date VARCHAR(32),
    order_estimated_delivery_date VARCHAR(32),
    INDEX idx_orders_customer (customer_id),
    INDEX idx_orders_status_date (order_status, order_purchase_timestamp)
);

CREATE TABLE IF NOT EXISTS order_items (
    order_id VARCHAR(64),
    order_item_id INT,
    product_id VARCHAR(64),
    seller_id VARCHAR(64),
    shipping_limit_date VARCHAR(32),
    price DECIMAL(12, 2),
    freight_value DECIMAL(12, 2),
    INDEX idx_items_order (order_id),
    INDEX idx_items_seller (seller_id)
);

CREATE TABLE IF NOT EXISTS order_payments (
    order_id VARCHAR(64),
    payment_sequential INT,
    payment_type VARCHAR(32),
    payment_installments INT,
    payment_value DECIMAL(12, 2),
    INDEX idx_payments_order (order_id)
);

CREATE TABLE IF NOT EXISTS order_review (
    review_id VARCHAR(64),
    order_id VARCHAR(64),
    review_score INT,
    review_comment_title TEXT,
    review_comment_message TEXT,
    review_creation_date VARCHAR(32),
    review_answer_timestamp VARCHAR(32),
    INDEX idx_reviews_order (order_id)
);


SHOW VARIABLES LIKE 'secure_file_priv';

USE marketplace_ops;
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_customers_dataset.csv'
INTO TABLE customers
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_sellers_dataset.csv'
INTO TABLE sellers
FIELDS TERMINATED BY ',' ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_orders_dataset.csv'
INTO TABLE orders
FIELDS TERMINATED BY ',' ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_order_items_dataset.csv'
INTO TABLE order_items
FIELDS TERMINATED BY ',' ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_order_payments_dataset.csv'
INTO TABLE order_payments
FIELDS TERMINATED BY ',' ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

USE marketplace_ops;

TRUNCATE TABLE order_review;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_order_reviews_dataset.csv'
INTO TABLE order_review
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;

SHOW WARNINGS;

SELECT 'customers' AS tbl, COUNT(*) AS rows_loaded FROM customers
UNION ALL SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL SELECT 'order_review', COUNT(*) FROM order_review;

CREATE OR REPLACE VIEW vw_clean_reviews AS
WITH parsed_reviews AS (
    SELECT
        review_id,
        order_id,
        review_score,
        review_comment_title,
        review_comment_message,
        STR_TO_DATE(review_creation_date, '%Y-%m-%d %H:%i:%s') AS review_created_at
    FROM order_review
),
ranked_reviews AS (
    SELECT
        review_id,
        order_id,
        review_score,
        review_comment_title,
        review_comment_message,
        review_created_at,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY review_created_at DESC, review_id DESC
        ) AS rn
    FROM parsed_reviews
)
SELECT
    review_id,
    order_id,
    review_score,
    review_comment_title,
    review_comment_message,
    review_created_at
FROM ranked_reviews
WHERE rn = 1;

CREATE OR REPLACE VIEW vw_order_master AS
WITH parsed_orders AS (
    SELECT
        order_id,
        customer_id,
        order_status,
        STR_TO_DATE(order_purchase_timestamp, '%Y-%m-%d %H:%i:%s') AS purchased_at,
        STR_TO_DATE(order_approved_at, '%Y-%m-%d %H:%i:%s') AS approved_at,
        STR_TO_DATE(order_delivered_carrier_date, '%Y-%m-%d %H:%i:%s') AS shipped_at,
        STR_TO_DATE(order_delivered_customer_date, '%Y-%m-%d %H:%i:%s') AS delivered_at,
        STR_TO_DATE(order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s') AS estimated_delivery_at
    FROM orders
),
order_financials AS (
    SELECT
        order_id,
        SUM(price) AS item_revenue,
        SUM(freight_value) AS freight_revenue,
        SUM(price + freight_value) AS total_gmv,
        COUNT(*) AS item_count,
        COUNT(DISTINCT seller_id) AS distinct_seller_count
    FROM order_items
    GROUP BY order_id
),
ranked_payments AS (
    SELECT
        order_id,
        payment_type,
        payment_installments,
        payment_value,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY payment_value DESC, payment_sequential ASC
        ) AS pay_rn
    FROM order_payments
),
payment_summary AS (
    SELECT
        order_id,
        MAX(CASE WHEN pay_rn = 1 THEN payment_type END) AS primary_payment_type,
        MAX(payment_installments) AS max_installments,
        SUM(payment_value) AS total_paid,
        COUNT(*) AS payment_attempts
    FROM ranked_payments
    GROUP BY order_id
)
SELECT
    po.order_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    po.order_status,
    po.purchased_at,
    po.approved_at,
    po.shipped_at,
    po.delivered_at,
    po.estimated_delivery_at,
    TIMESTAMPDIFF(HOUR, po.purchased_at, po.delivered_at) / 24.0 AS actual_lead_days,
    TIMESTAMPDIFF(HOUR, po.purchased_at, po.estimated_delivery_at) / 24.0 AS promised_lead_days,
    TIMESTAMPDIFF(HOUR, po.estimated_delivery_at, po.delivered_at) / 24.0 AS delay_days,
    COALESCE(f.item_revenue, 0) AS item_revenue,
    COALESCE(f.freight_revenue, 0) AS freight_revenue,
    COALESCE(f.total_gmv, 0) AS total_gmv,
    COALESCE(f.item_count, 0) AS item_count,
    COALESCE(f.distinct_seller_count, 0) AS distinct_seller_count,
    ps.primary_payment_type,
    COALESCE(ps.max_installments, 1) AS max_installments,
    COALESCE(ps.total_paid, 0) AS total_paid,
    COALESCE(ps.payment_attempts, 0) AS payment_attempts,
    r.review_score,
    CASE
        WHEN r.review_comment_message IS NOT NULL AND TRIM(r.review_comment_message) <> ''
        THEN 1 ELSE 0
    END AS has_written_review
FROM parsed_orders po
JOIN customers c
    ON po.customer_id = c.customer_id
LEFT JOIN order_financials f
    ON po.order_id = f.order_id
LEFT JOIN payment_summary ps
    ON po.order_id = ps.order_id
LEFT JOIN vw_clean_reviews r
    ON po.order_id = r.order_id;
    
-- Delivery delays vs. review score & repeat purchasing:

WITH valid_delivered AS (
    SELECT
        *,
        COUNT(*) OVER (PARTITION BY customer_unique_id) AS delivered_orders_per_customer,
        LEAD(purchased_at) OVER (
            PARTITION BY customer_unique_id
            ORDER BY purchased_at, order_id
        ) AS next_delivered_order_at
    FROM vw_order_master
    WHERE order_status = 'delivered'
      AND delivered_at IS NOT NULL
      AND estimated_delivery_at IS NOT NULL
      AND actual_lead_days >= 0
),
bucketed AS (
    SELECT
        *,
        CASE
            WHEN delay_days <= -3 THEN '1. Early (>3d early)'
            WHEN delay_days <= 0  THEN '2. On-Time (0-3d early)'
            WHEN delay_days <= 3  THEN '3. Minor Delay (1-3d late)'
            WHEN delay_days <= 7  THEN '4. Moderate Delay (4-7d late)'
            ELSE '5. Severe Delay (>7d late)'
        END AS delivery_sla_bucket
    FROM valid_delivered
)
SELECT
    delivery_sla_bucket,
    COUNT(*) AS total_orders,
    ROUND(AVG(review_score), 2) AS avg_review_score,
    ROUND(
        100.0 * SUM(CASE WHEN review_score <= 2 THEN 1 ELSE 0 END)
        / NULLIF(COUNT(review_score), 0),
        2
    ) AS pct_detractor_reviews,
    ROUND(
        100.0 * SUM(CASE WHEN delivered_orders_per_customer > 1 THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_customer_rate_pct,
    ROUND(
        100.0 * SUM(
            CASE
                WHEN next_delivered_order_at IS NOT NULL
                 AND DATEDIFF(next_delivered_order_at, delivered_at) BETWEEN 1 AND 90
                THEN 1 ELSE 0
            END
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_90d_pct,
    ROUND(SUM(total_gmv), 2) AS total_gmv
FROM bucketed
GROUP BY delivery_sla_bucket
ORDER BY delivery_sla_bucket;

-- Seller & regional fulfillment bottlenecks (Intra-State vs. Inter-State):

USE marketplace_ops;

WITH item_fulfillment AS (
    SELECT
        oi.order_id,
        oi.order_item_id,
        oi.seller_id,
        s.seller_state,
        c.customer_state,
        CASE
            WHEN s.seller_state = c.customer_state THEN 'Intra-State (Local)'
            ELSE 'Inter-State (Cross-Region)'
        END AS lane_type,
        (oi.price + oi.freight_value) AS item_gmv,
        STR_TO_DATE(o.order_approved_at, '%Y-%m-%d %H:%i:%s') AS approved_at,
        STR_TO_DATE(o.order_delivered_carrier_date, '%Y-%m-%d %H:%i:%s') AS shipped_at,
        STR_TO_DATE(o.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s') AS delivered_at,
        STR_TO_DATE(o.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s') AS estimated_delivery_at,
        r.review_score
    FROM order_items oi
    JOIN orders o
        ON oi.order_id = o.order_id
    JOIN sellers s
        ON oi.seller_id = s.seller_id
    JOIN customers c
        ON o.customer_id = c.customer_id
    LEFT JOIN vw_clean_reviews r
        ON o.order_id = r.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
)
SELECT
    seller_state,
    customer_state,
    lane_type,
    COUNT(DISTINCT order_id) AS distinct_orders,
    COUNT(*) AS order_item_rows,
    ROUND(SUM(item_gmv), 2) AS lane_gmv,
    ROUND(AVG(TIMESTAMPDIFF(HOUR, approved_at, shipped_at) / 24.0), 2) AS avg_seller_dispatch_days,
    ROUND(AVG(TIMESTAMPDIFF(HOUR, shipped_at, delivered_at) / 24.0), 2) AS avg_carrier_transit_days,
    ROUND(
        100.0 * SUM(CASE WHEN delivered_at > estimated_delivery_at THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*), 0),
        2
    ) AS late_delivery_pct,
    ROUND(AVG(review_score), 2) AS avg_review_score
FROM item_fulfillment
GROUP BY seller_state, customer_state, lane_type
HAVING distinct_orders >= 100
ORDER BY late_delivery_pct DESC, lane_gmv DESC;

-- Payment behaviors vs. cancellations, review scores, and repeat rates:

WITH cust_orders AS (
    SELECT
        *,
        COUNT(*) OVER (PARTITION BY customer_unique_id) AS total_cust_orders
    FROM vw_order_master
)
SELECT
    primary_payment_type,
    CASE
        WHEN max_installments <= 1 THEN '1x (Full Upfront)'
        WHEN max_installments BETWEEN 2 AND 4 THEN '2-4x Installments'
        ELSE '5x+ Installments'
    END AS installment_tier,
    COUNT(*) AS total_orders,
    ROUND(
        100.0 * SUM(CASE WHEN order_status IN ('canceled', 'unavailable') THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*), 0),
        2
    ) AS cancellation_rate_pct,
    ROUND(AVG(total_gmv), 2) AS avg_order_value,
    ROUND(AVG(review_score), 2) AS avg_review_score,
    ROUND(
        100.0 * SUM(CASE WHEN total_cust_orders > 1 THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_rate_pct
FROM cust_orders
WHERE primary_payment_type IS NOT NULL
GROUP BY primary_payment_type, installment_tier
ORDER BY total_orders DESC;