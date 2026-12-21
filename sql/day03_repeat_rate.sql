-- ============================================================
-- Day 3 项目 | 客户复购概览
--
-- 目标：
--   在 2017-01-01 至 2018-08-31 的 delivered 订单中，统计：
--   1) total_customers：有成交订单的客户数（按 customer_unique_id 去重）
--   2) repeat_customers：成交订单数 >= 2 的客户数
--   3) repeat_rate_pct：复购客户数 / 总客户数 * 100
--   4) total_orders：成交订单总数
--   5) avg_orders_per_customer：人均成交订单数
--   6) repeat_customer_order_share_pct：复购客户贡献的订单数 / 总订单数 * 100
--   结果只有一行；比率保留 2 位小数。
--
-- 口径：
--   - 客户身份 = customers.customer_unique_id
--   - 一个客户的 order_count = 分析期内该客户 distinct order_id 的数量
--   - 复购客户 = order_count >= 2
--   - “复购客户贡献订单”包含该客户的首单和后续订单
--   - 只看 orders 表即可，不要连接 order_items（一件商品不是一单）
--
-- 提示：
--   1. 先用 CTE 按 customer_unique_id 聚合，得到每个客户的 order_count。
--   2. 外层用 SUM(CASE WHEN 条件 THEN 1 ELSE 0 END) 做条件计数。
--   3. 条件求和也可以用 SUM(CASE WHEN 条件 THEN order_count ELSE 0 END)。
--   4. 注意分母、分子要使用同一个分析范围和同一套客户口径。
--
-- 答案区：
--

USE olist;

-- 在这里写你的查询：
WITH c_orders AS (
  SELECT
    c.customer_unique_id,
    COUNT(DISTINCT o.order_id) AS order_count
  FROM orders AS o
  JOIN customers AS c
    ON o.customer_id = c.customer_id
  WHERE o.order_purchase_timestamp >= '2017-01-01'
    AND o.order_purchase_timestamp < '2018-09-01'
    AND o.order_status = 'delivered'
  GROUP BY c.customer_unique_id
),
base AS (
  SELECT
    COUNT(*) AS total_customers,
    SUM(CASE 
          WHEN order_count >= 2 
          THEN 1 
          ELSE 0 END) AS repeat_customers,
    SUM(order_count) AS total_orders,
    SUM(CASE 
          WHEN order_count >= 2 
          THEN order_count 
          ELSE 0 END) AS repeat_customer_orders
  FROM c_orders
)
SELECT
  total_customers,
  repeat_customers,
  ROUND(repeat_customers / NULLIF(total_customers, 0) * 100, 2) AS repeat_rate_pct,
  total_orders,
  ROUND(total_orders / NULLIF(total_customers, 0), 2) AS avg_orders_per_customer,
  ROUND(repeat_customer_orders / NULLIF(total_orders, 0) * 100, 2) AS repeat_customer_order_share_pct
FROM base;