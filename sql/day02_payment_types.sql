-- ============================================================
-- Day 2 项目 | 支付方式分布
--
-- 目标：
--   按支付方式（payment_type）统计 2017-01 至 2018-08 的：
--   1) payment_type：支付方式
--   2) order_count：涉及该支付方式的成交订单量
--   3) payment_count：支付记录数
--   4) total_payment：支付金额合计
--   结果按 total_payment 从高到低输出。
--
-- 统一口径：
--   - 订单状态 order_status = 'delivered'
--   - 分析期：order_purchase_timestamp >= '2017-01-01'
--              且 order_purchase_timestamp < '2018-09-01'
--   - 本题统计“有支付记录的已送达订单”
--
-- 提示：
--   1. 表链：orders → order_payments，通过 order_id 连接。
--   2. 一个订单可能有多次支付，所以这里也是 fan-out：
--      COUNT(*) 数的是支付记录数，COUNT(DISTINCT o.order_id) 才是订单数。
--   3. payment_count 用 COUNT(*)；total_payment 用 SUM(p.payment_value)。
--   4. 本题不要再连接 order_items，避免商品明细和支付记录互相放大。
--   5. 按 p.payment_type 分组，按 total_payment 降序。
--
-- 答案区：
--

USE olist;

-- 在这里写你的查询：
SELECT payment_type,
       COUNT(distinct o.order_id) as order_count,
       COUNT(*) AS payment_count,
       SUM(payment_value) AS total_payment
FROM orders AS o
JOIN order_payments AS op
  ON o.order_id = op.order_id
WHERE order_status = 'delivered'
  AND order_purchase_timestamp >= '2017-01-01'
  AND order_purchase_timestamp < '2018-09-01'
GROUP BY payment_type
ORDER BY total_payment DESC;
