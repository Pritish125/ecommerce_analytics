-- ============================================================
-- E-Commerce Revenue & Customer Intelligence Platform
-- Step 3: Database Schema Creation
-- ============================================================

-- Customers Table
CREATE TABLE IF NOT EXISTS customers (
    customer_id         VARCHAR(50) PRIMARY KEY,
    customer_unique_id  VARCHAR(50),
    customer_zip_code   VARCHAR(10),
    customer_city       VARCHAR(100),
    customer_state      CHAR(2)
);

-- Sellers Table
CREATE TABLE IF NOT EXISTS sellers (
    seller_id           VARCHAR(50) PRIMARY KEY,
    seller_zip_code     VARCHAR(10),
    seller_city         VARCHAR(100),
    seller_state        CHAR(2)
);

-- Products Table
CREATE TABLE IF NOT EXISTS products (
    product_id                  VARCHAR(50) PRIMARY KEY,
    product_category_name       VARCHAR(100),
    product_name_length         INT,
    product_description_length  INT,
    product_photos_qty          INT,
    product_weight_g            FLOAT,
    product_length_cm           FLOAT,
    product_height_cm           FLOAT,
    product_width_cm            FLOAT
);

-- Orders Table
CREATE TABLE IF NOT EXISTS orders (
    order_id                        VARCHAR(50) PRIMARY KEY,
    customer_id                     VARCHAR(50) REFERENCES customers(customer_id),
    order_status                    VARCHAR(30),
    order_purchase_timestamp        TIMESTAMP,
    order_approved_at               TIMESTAMP,
    order_delivered_carrier_date    TIMESTAMP,
    order_delivered_customer_date   TIMESTAMP,
    order_estimated_delivery_date   TIMESTAMP
);

-- Order Items Table
CREATE TABLE IF NOT EXISTS order_items (
    order_id            VARCHAR(50) REFERENCES orders(order_id),
    order_item_id       INT,
    product_id          VARCHAR(50) REFERENCES products(product_id),
    seller_id           VARCHAR(50) REFERENCES sellers(seller_id),
    shipping_limit_date TIMESTAMP,
    price               NUMERIC(10,2),
    freight_value       NUMERIC(10,2),
    PRIMARY KEY (order_id, order_item_id)
);

-- Payments Table
CREATE TABLE IF NOT EXISTS payments (
    order_id                VARCHAR(50) REFERENCES orders(order_id),
    payment_sequential      INT,
    payment_type            VARCHAR(30),
    payment_installments    INT,
    payment_value           NUMERIC(10,2),
    PRIMARY KEY (order_id, payment_sequential)
);

-- Reviews Table
CREATE TABLE IF NOT EXISTS reviews (
    review_id               VARCHAR(50) PRIMARY KEY,
    order_id                VARCHAR(50) REFERENCES orders(order_id),
    review_score            INT CHECK (review_score BETWEEN 1 AND 5),
    review_comment_title    TEXT,
    review_comment_message  TEXT,
    review_creation_date    TIMESTAMP,
    review_answer_timestamp TIMESTAMP
);

-- Geolocation Table
CREATE TABLE IF NOT EXISTS geolocation (
    geolocation_zip_code_prefix VARCHAR(10),
    geolocation_lat             FLOAT,
    geolocation_lng             FLOAT,
    geolocation_city            VARCHAR(100),
    geolocation_state           CHAR(2)
);

-- Product Category Name Translation
CREATE TABLE IF NOT EXISTS product_category_name_translation (
    product_category_name           VARCHAR(100) PRIMARY KEY,
    product_category_name_english   VARCHAR(100)
);

-- ============================================================
-- LOAD CSV FILES (adjust path as needed)
-- ============================================================
-- \COPY customers FROM 'data/olist_customers_dataset.csv' DELIMITER ',' CSV HEADER;
-- \COPY sellers FROM 'data/olist_sellers_dataset.csv' DELIMITER ',' CSV HEADER;
-- \COPY products FROM 'data/olist_products_dataset.csv' DELIMITER ',' CSV HEADER;
-- \COPY orders FROM 'data/olist_orders_dataset.csv' DELIMITER ',' CSV HEADER;
-- \COPY order_items FROM 'data/olist_order_items_dataset.csv' DELIMITER ',' CSV HEADER;
-- \COPY payments FROM 'data/olist_order_payments_dataset.csv' DELIMITER ',' CSV HEADER;
-- \COPY reviews FROM 'data/olist_order_reviews_dataset.csv' DELIMITER ',' CSV HEADER;
-- \COPY geolocation FROM 'data/olist_geolocation_dataset.csv' DELIMITER ',' CSV HEADER;
-- \COPY product_category_name_translation FROM 'data/product_category_name_translation.csv' DELIMITER ',' CSV HEADER;
