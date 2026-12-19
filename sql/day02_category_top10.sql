-- ============================================================
-- Day 2 项目 | 品类 GMV Top 10
--
-- 目标：
--   按商品品类统计 2017-01 至 2018-08 的：
--   1) category：英文品类名（没有翻译时回退葡语名，仍为空用 unknown）
--   2) order_count：成交订单量
--   3) gmv：商品成交额（不含运费）
--   结果按 gmv 从高到低取前 10。
--
-- 统一口径：
--   - 订单状态 order_status = 'delivered'
--   - 分析期：order_purchase_timestamp >= '2017-01-01'
--              且 order_purchase_timestamp < '2018-09-01'
--   - GMV = SUM(order_items.price)，不含 freight_value
--
-- 提示：
--   1. 表链：orders → order_items → products → product_category_name_translation。
--   2. 翻译表用 LEFT JOIN，防止没有翻译的商品被丢掉。
--   3. 品类名用 COALESCE(英文名, 葡语名, 'unknown') 做回退。
--   4. 一条订单可以有多条明细，订单数用 COUNT(DISTINCT o.order_id)。
--   5. 按 category 分组，按 gmv 降序，最后 LIMIT 10。
--   6. 本题不要连接 payments 或 reviews，避免额外的 fan-out。
--
-- 答案区：
--

USE olist;

-- 在这里写你的查询：
SELECT COALESCE(pc.product_category_name_english,p.product_category_name,'unknown') AS category,
       COUNT(DISTINCT o.order_id) AS order_count,
       SUM(oi.price) AS GMV
FROM orders AS o
JOIN order_items AS oi
  ON o.order_id = oi.order_id
JOIN products AS p
  ON p.product_id = oi.product_id
LEFT JOIN product_category_name_translation AS pc
  ON p.product_category_name = pc.product_category_name
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND order_purchase_timestamp < '2018-09-01'
GROUP BY category
ORDER BY GMV DESC
LIMIT 10;

  

