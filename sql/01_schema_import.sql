-- Olist E-Commerce: schema + import (MySQL/MariaDB XAMPP)
-- Jalankan dari shell XAMPP:  mysql -u root --local-infile=1 < sql/01_schema_import.sql
-- Pastikan semua CSV Kaggle sudah ada di folder data/

CREATE DATABASE IF NOT EXISTS olist CHARACTER SET utf8mb4;
USE olist;
SET GLOBAL local_infile = 1;

DROP TABLE IF EXISTS customers, orders, order_items, payments, reviews, products, sellers, category_translation;

CREATE TABLE customers (
  customer_id VARCHAR(32) PRIMARY KEY,
  customer_unique_id VARCHAR(32),
  customer_zip_code_prefix VARCHAR(5),
  customer_city VARCHAR(64),
  customer_state CHAR(2)
);

CREATE TABLE orders (
  order_id VARCHAR(32) PRIMARY KEY,
  customer_id VARCHAR(32),
  order_status VARCHAR(16),
  order_purchase_timestamp DATETIME,
  order_approved_at DATETIME NULL,
  order_delivered_carrier_date DATETIME NULL,
  order_delivered_customer_date DATETIME NULL,
  order_estimated_delivery_date DATETIME
);

CREATE TABLE order_items (
  order_id VARCHAR(32),
  order_item_id INT,
  product_id VARCHAR(32),
  seller_id VARCHAR(32),
  shipping_limit_date DATETIME,
  price DECIMAL(10,2),
  freight_value DECIMAL(10,2),
  PRIMARY KEY (order_id, order_item_id)
);

CREATE TABLE payments (
  order_id VARCHAR(32),
  payment_sequential INT,
  payment_type VARCHAR(20),
  payment_installments INT,
  payment_value DECIMAL(10,2)
);

CREATE TABLE reviews (
  review_id VARCHAR(32),
  order_id VARCHAR(32),
  review_score TINYINT,
  review_comment_title TEXT,
  review_comment_message TEXT,
  review_creation_date DATETIME,
  review_answer_timestamp DATETIME
);

CREATE TABLE products (
  product_id VARCHAR(32) PRIMARY KEY,
  product_category_name VARCHAR(64),
  product_name_lenght INT NULL,
  product_description_lenght INT NULL,
  product_photos_qty INT NULL,
  product_weight_g INT NULL,
  product_length_cm INT NULL,
  product_height_cm INT NULL,
  product_width_cm INT NULL
);

CREATE TABLE sellers (
  seller_id VARCHAR(32) PRIMARY KEY,
  seller_zip_code_prefix VARCHAR(5),
  seller_city VARCHAR(64),
  seller_state CHAR(2)
);

CREATE TABLE category_translation (
  product_category_name VARCHAR(64) PRIMARY KEY,
  product_category_name_english VARCHAR(64)
);

-- Ganti path jika folder berbeda
LOAD DATA LOCAL INFILE 'D:/Daily/portfolio/olist-sales-analysis/data/olist_customers_dataset.csv'
INTO TABLE customers FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'D:/Daily/portfolio/olist-sales-analysis/data/olist_orders_dataset.csv'
INTO TABLE orders FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(order_id, customer_id, order_status, @p, @a, @c, @d, @e)
SET order_purchase_timestamp = NULLIF(@p,''),
    order_approved_at = NULLIF(@a,''),
    order_delivered_carrier_date = NULLIF(@c,''),
    order_delivered_customer_date = NULLIF(@d,''),
    order_estimated_delivery_date = NULLIF(TRIM(TRAILING '\r' FROM @e),'');

LOAD DATA LOCAL INFILE 'D:/Daily/portfolio/olist-sales-analysis/data/olist_order_items_dataset.csv'
INTO TABLE order_items FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'D:/Daily/portfolio/olist-sales-analysis/data/olist_order_payments_dataset.csv'
INTO TABLE payments FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'D:/Daily/portfolio/olist-sales-analysis/data/olist_order_reviews_dataset.csv'
INTO TABLE reviews FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(review_id, order_id, review_score, @t, @m, @c, @a)
SET review_comment_title = NULLIF(@t,''), review_comment_message = NULLIF(@m,''),
    review_creation_date = NULLIF(@c,''), review_answer_timestamp = NULLIF(TRIM(TRAILING '\r' FROM @a),'');

LOAD DATA LOCAL INFILE 'D:/Daily/portfolio/olist-sales-analysis/data/olist_products_dataset.csv'
INTO TABLE products FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(product_id, @cat, @n, @d, @ph, @w, @l, @h, @wd)
SET product_category_name = NULLIF(@cat,''), product_name_lenght = NULLIF(@n,''),
    product_description_lenght = NULLIF(@d,''), product_photos_qty = NULLIF(@ph,''),
    product_weight_g = NULLIF(@w,''), product_length_cm = NULLIF(@l,''),
    product_height_cm = NULLIF(@h,''), product_width_cm = NULLIF(TRIM(TRAILING '\r' FROM @wd),'');

LOAD DATA LOCAL INFILE 'D:/Daily/portfolio/olist-sales-analysis/data/olist_sellers_dataset.csv'
INTO TABLE sellers FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'D:/Daily/portfolio/olist-sales-analysis/data/product_category_name_translation.csv'
INTO TABLE category_translation FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\r\n' IGNORE 1 LINES;

-- Cek jumlah baris (harusnya sekitar: customers 99441, orders 99441, order_items 112650,
-- payments 103886, reviews 99224, products 32951, sellers 3095, category_translation 71)
SELECT 'customers', COUNT(*) FROM customers UNION ALL
SELECT 'orders', COUNT(*) FROM orders UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items UNION ALL
SELECT 'payments', COUNT(*) FROM payments UNION ALL
SELECT 'reviews', COUNT(*) FROM reviews UNION ALL
SELECT 'products', COUNT(*) FROM products UNION ALL
SELECT 'sellers', COUNT(*) FROM sellers UNION ALL
SELECT 'category_translation', COUNT(*) FROM category_translation;
