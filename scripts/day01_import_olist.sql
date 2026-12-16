-- ============================================================
-- Day 01 | 导入 Olist 9 张表到 MySQL
--
-- 适用环境：MySQL 8.0（本机 root@localhost）
-- 数据位置：C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/
-- 说明：MySQL 的 secure_file_priv 指向 Uploads，因此用服务器端
--       LOAD DATA INFILE（不带 LOCAL），不需要改 Workbench 连接设置。
-- 评论表使用 scripts/prepare_olist_reviews_tsv.py 生成的清洗后 TSV：
-- 原始评论 CSV 中有不规范的 \" 转义，直接导入会导致 MySQL 列错位。
--
-- 注意：脚本会删除并重建 olist 库中的这 9 张表；重复执行会清空这 9 张表。
-- 执行方式：在 Workbench 中打开本文件，按 Ctrl+Shift+Enter 执行全部语句。
-- ============================================================

SET NAMES utf8mb4;

CREATE DATABASE IF NOT EXISTS olist
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_0900_ai_ci;

USE olist;

DROP TABLE IF EXISTS order_reviews;
DROP TABLE IF EXISTS order_payments;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS sellers;
DROP TABLE IF EXISTS geolocation;
DROP TABLE IF EXISTS product_category_name_translation;

-- ------------------------------------------------------------
-- 1. 建表
-- ------------------------------------------------------------

CREATE TABLE customers (
  customer_id VARCHAR(32) NOT NULL,
  customer_unique_id VARCHAR(32) NOT NULL,
  customer_zip_code_prefix VARCHAR(10) NOT NULL,
  customer_city VARCHAR(100) NOT NULL,
  customer_state CHAR(2) NOT NULL,
  PRIMARY KEY (customer_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE orders (
  order_id VARCHAR(32) NOT NULL,
  customer_id VARCHAR(32) NOT NULL,
  order_status VARCHAR(20) NOT NULL,
  order_purchase_timestamp DATETIME NOT NULL,
  order_approved_at DATETIME NULL,
  order_delivered_carrier_date DATETIME NULL,
  order_delivered_customer_date DATETIME NULL,
  order_estimated_delivery_date DATETIME NOT NULL,
  PRIMARY KEY (order_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE order_items (
  order_id VARCHAR(32) NOT NULL,
  order_item_id INT NOT NULL,
  product_id VARCHAR(32) NOT NULL,
  seller_id VARCHAR(32) NOT NULL,
  shipping_limit_date DATETIME NOT NULL,
  price DECIMAL(10,2) NOT NULL,
  freight_value DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (order_id, order_item_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE order_payments (
  order_id VARCHAR(32) NOT NULL,
  payment_sequential INT NOT NULL,
  payment_type VARCHAR(20) NOT NULL,
  payment_installments INT NOT NULL,
  payment_value DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (order_id, payment_sequential)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE order_reviews (
  review_row_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  review_id VARCHAR(32) NOT NULL,
  order_id VARCHAR(32) NOT NULL,
  review_score TINYINT UNSIGNED NOT NULL,
  review_comment_title VARCHAR(100) NULL,
  review_comment_message TEXT NULL,
  review_creation_date DATETIME NOT NULL,
  review_answer_timestamp DATETIME NOT NULL,
  PRIMARY KEY (review_row_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE products (
  product_id VARCHAR(32) NOT NULL,
  product_category_name VARCHAR(100) NULL,
  -- 下面 5 个字段保留 Olist 原始拼写：lenght 不是 length
  product_name_lenght INT NULL,
  product_description_lenght INT NULL,
  product_photos_qty INT NULL,
  product_weight_g INT NULL,
  product_length_cm INT NULL,
  product_height_cm INT NULL,
  product_width_cm INT NULL,
  PRIMARY KEY (product_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE sellers (
  seller_id VARCHAR(32) NOT NULL,
  seller_zip_code_prefix VARCHAR(10) NOT NULL,
  seller_city VARCHAR(100) NOT NULL,
  seller_state CHAR(2) NOT NULL,
  PRIMARY KEY (seller_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE geolocation (
  geolocation_zip_code_prefix VARCHAR(10) NOT NULL,
  geolocation_lat DOUBLE NOT NULL,
  geolocation_lng DOUBLE NOT NULL,
  geolocation_city VARCHAR(100) NOT NULL,
  geolocation_state CHAR(2) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE product_category_name_translation (
  product_category_name VARCHAR(100) NOT NULL,
  product_category_name_english VARCHAR(100) NOT NULL,
  PRIMARY KEY (product_category_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ------------------------------------------------------------
-- 2. 导入 CSV
--    空字符串转 NULL；CRLF 文件最后一列会带 \r，需要 TRIM。
-- ------------------------------------------------------------

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_customers_dataset.csv'
INTO TABLE customers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, @customer_state)
SET customer_state = TRIM(TRAILING '\r' FROM @customer_state);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_orders_dataset.csv'
INTO TABLE orders
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, customer_id, order_status, order_purchase_timestamp,
 @order_approved_at, @order_delivered_carrier_date,
 @order_delivered_customer_date, @order_estimated_delivery_date)
SET
  order_approved_at = NULLIF(@order_approved_at, ''),
  order_delivered_carrier_date = NULLIF(@order_delivered_carrier_date, ''),
  order_delivered_customer_date = NULLIF(@order_delivered_customer_date, ''),
  order_estimated_delivery_date = TRIM(TRAILING '\r' FROM @order_estimated_delivery_date);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_order_items_dataset.csv'
INTO TABLE order_items
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, order_item_id, product_id, seller_id, shipping_limit_date, price, @freight_value)
SET freight_value = TRIM(TRAILING '\r' FROM @freight_value);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_order_payments_dataset.csv'
INTO TABLE order_payments
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, payment_sequential, payment_type, payment_installments, @payment_value)
SET payment_value = TRIM(TRAILING '\r' FROM @payment_value);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_order_reviews_clean.tsv'
INTO TABLE order_reviews
CHARACTER SET utf8mb4
FIELDS TERMINATED BY '\t' ESCAPED BY '\\'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(review_id, order_id, review_score,
 @review_comment_title, @review_comment_message,
 review_creation_date, review_answer_timestamp)
SET
  review_comment_title = NULLIF(@review_comment_title, ''),
  review_comment_message = NULLIF(@review_comment_message, '');

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_products_dataset.csv'
INTO TABLE products
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(product_id, @product_category_name, @product_name_lenght, @product_description_lenght,
 @product_photos_qty, @product_weight_g, @product_length_cm, @product_height_cm,
 @product_width_cm)
SET
  product_category_name = NULLIF(@product_category_name, ''),
  product_name_lenght = NULLIF(@product_name_lenght, ''),
  product_description_lenght = NULLIF(@product_description_lenght, ''),
  product_photos_qty = NULLIF(@product_photos_qty, ''),
  product_weight_g = NULLIF(@product_weight_g, ''),
  product_length_cm = NULLIF(@product_length_cm, ''),
  product_height_cm = NULLIF(@product_height_cm, ''),
  product_width_cm = NULLIF(TRIM(TRAILING '\r' FROM @product_width_cm), '');

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_sellers_dataset.csv'
INTO TABLE sellers
CHARACTER SET utf8mb4
-- seller_city 有一处反斜杠值（rio de janeiro \rio de janeiro），关闭转义以保留原值
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(seller_id, seller_zip_code_prefix, seller_city, @seller_state)
SET seller_state = TRIM(TRAILING '\r' FROM @seller_state);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_geolocation_dataset.csv'
INTO TABLE geolocation
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, geolocation_city, @geolocation_state)
SET geolocation_state = TRIM(TRAILING '\r' FROM @geolocation_state);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/product_category_name_translation.csv'
INTO TABLE product_category_name_translation
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(product_category_name, @product_category_name_english)
SET product_category_name_english = TRIM(TRAILING '\r' FROM @product_category_name_english);

-- ------------------------------------------------------------
-- 3. 索引（导入完成后再建，导入更快）
-- ------------------------------------------------------------

CREATE INDEX idx_customers_unique_id ON customers (customer_unique_id);
CREATE INDEX idx_customers_state ON customers (customer_state);
CREATE INDEX idx_customers_zip ON customers (customer_zip_code_prefix);

CREATE INDEX idx_orders_customer_id ON orders (customer_id);
CREATE INDEX idx_orders_status ON orders (order_status);
CREATE INDEX idx_orders_purchase_ts ON orders (order_purchase_timestamp);
CREATE INDEX idx_orders_delivered_customer_date ON orders (order_delivered_customer_date);

CREATE INDEX idx_order_items_product_id ON order_items (product_id);
CREATE INDEX idx_order_items_seller_id ON order_items (seller_id);

CREATE INDEX idx_order_payments_type ON order_payments (payment_type);

CREATE INDEX idx_order_reviews_order_id ON order_reviews (order_id);
CREATE INDEX idx_order_reviews_review_id ON order_reviews (review_id);

CREATE INDEX idx_products_category ON products (product_category_name);
CREATE INDEX idx_sellers_state ON sellers (seller_state);
CREATE INDEX idx_geolocation_zip ON geolocation (geolocation_zip_code_prefix);

-- ------------------------------------------------------------
-- 4. 核对行数：9 张表应全部显示 OK
-- ------------------------------------------------------------

SELECT
  table_name,
  row_count,
  expected_row_count,
  IF(row_count = expected_row_count, 'OK', 'CHECK') AS status
FROM (
  SELECT 'customers' AS table_name, COUNT(*) AS row_count, 99441 AS expected_row_count FROM customers
  UNION ALL
  SELECT 'geolocation', COUNT(*), 1000163 FROM geolocation
  UNION ALL
  SELECT 'order_items', COUNT(*), 112650 FROM order_items
  UNION ALL
  SELECT 'order_payments', COUNT(*), 103886 FROM order_payments
  UNION ALL
  SELECT 'order_reviews', COUNT(*), 99224 FROM order_reviews
  UNION ALL
  SELECT 'orders', COUNT(*), 99441 FROM orders
  UNION ALL
  SELECT 'product_category_name_translation', COUNT(*), 71 FROM product_category_name_translation
  UNION ALL
  SELECT 'products', COUNT(*), 32951 FROM products
  UNION ALL
  SELECT 'sellers', COUNT(*), 3095 FROM sellers
) AS counts;
