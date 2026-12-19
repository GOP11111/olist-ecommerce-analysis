-- ============================================================
-- Day 2 项目 | 月度 GMV 与订单量
--
-- 目标：
--   按“下单月份”统计 2017-01 至 2018-08 的：
--   1) month：月份，格式 YYYY-MM
--   2) order_count：成交订单量
--   3) gmv：商品成交额（不含运费）
--
-- 统一口径：
--   - 订单状态 order_status = 'delivered'
--   - 分析期：order_purchase_timestamp >= '2017-01-01'
--              且 order_purchase_timestamp < '2018-09-01'
--   - GMV = SUM(order_items.price)，不含 freight_value
--   - 结果按月份升序
--
-- 提示：
--   1. 需要用 orders 和 order_items，通过 order_id 连接。
--   2. 一条订单有多条明细，注意订单数不要写成 COUNT(*)。
--   3. 月份可以用 DATE_FORMAT(..., '%Y-%m')。
--   4. 这是项目的第一条 SQL，先自己写；今天只有 30 分钟，卡住 8 分钟就发我。
--
-- 答案区：
--

USE olist;

-- 在这里写你的查询：
SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS month,
       COUNT(distinct o.order_id) AS order_count,
       SUM(oi.price) AS GMV
FROM orders AS o
JOIN order_items AS oi
  ON o.order_id = oi.order_id
WHERE order_status = 'delivered'
  AND order_purchase_timestamp >= '2017-01-01'
  AND order_purchase_timestamp < '2018-09-01'
GROUP BY month;


