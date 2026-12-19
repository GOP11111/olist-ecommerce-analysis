-- ============================================================
-- Day 2 项目 | 客户州 GMV Top 10
--
-- 目标：
--   按客户所在州（customer_state）统计 2017-01 至 2018-08 的：
--   1) state：州代码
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
--   1. 表链：orders → customers（customer_id），orders → order_items（order_id）。
--   2. 本数据集里 customers 与 orders 通过 customer_id 一一对应；
--      order_items 对订单是一对多，仍然是 fan-out 风险点。
--   3. 订单数用 COUNT(DISTINCT o.order_id)。
--   4. WHERE 同时限定 delivered 和分析期。
--   5. 按 c.customer_state 分组，按 gmv 降序，最后 LIMIT 10。
--   6. 本题不要连接 payments 或 reviews。
--
-- 答案区：
--

USE olist;

-- 在这里写你的查询：
SELECT c.customer_state AS state,
       COUNT(distinct o.order_id) AS order_count,
       SUM(oi.price) AS GMV
FROM orders AS o
JOIN order_items AS oi
  ON o.order_id = oi.order_id
JOIN customers AS c
  ON o.customer_id = c.customer_id
WHERE order_purchase_timestamp >= '2017-01-01'
  AND order_purchase_timestamp < '2018-09-01'
  AND order_status = 'delivered'
GROUP BY state
ORDER BY GMV DESC
LIMIT 10;


