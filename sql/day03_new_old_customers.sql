-- ============================================================
-- Day 3 项目 | 每月新客/老客订单
--
-- 目标：
--   按月份统计 2017-01 至 2018-08 的交付订单，分为新客和老客：
--   1) month：下单月份，格式 YYYY-MM
--   2) customer_type：'new' 或 'old'
--   3) order_count：该月该类型的订单数
--   4) customer_count：该月该类型的独立客户数
--   结果按 month、customer_type 升序。
--
-- 定义：
--   - 客户身份 = customers.customer_unique_id
--   - 首单 = 该客户在整个数据集中最早的 delivered 订单
--   - new = 当前订单所在月份 = 该客户的首单月份
--   - old = 当前订单所在月份晚于首单月份
--   - 本题只统计 2017-01-01 至 2018-08-31 的订单，但首单必须用全历史计算
--
-- 提示：
--   1. 先用 CTE 计算全部 delivered 订单，并 JOIN customers 带上 customer_unique_id。
--   2. 在 CTE 中用窗口函数 MIN(order_purchase_timestamp) OVER (PARTITION BY customer_unique_id)
--      得到每个客户的首单时间。
--   3. 不要在最内层就按 2017-01 过滤，否则首单会被截断，老客会变成新客。
--   4. 外层再用 CASE 比较“订单月份”和“首单月份”，并在外层限制分析期。
--   5. 订单数用 COUNT(DISTINCT order_id)；客户数用 COUNT(DISTINCT customer_unique_id)。
--   6. 这是一条 CTE + 窗口函数 + 分组聚合的综合题。
--
-- 答案区：
--

USE olist;

-- 在这里写你的查询：
WITH first_orders AS (
  SELECT o.order_id,
         o.customer_id,
         o.order_purchase_timestamp,
         c.customer_unique_id,
         MIN(o.order_purchase_timestamp) OVER 
         (
           PARTITION BY c.customer_unique_id
           ORDER BY o.order_purchase_timestamp
         ) AS first_purchase
  FROM orders AS o
  JOIN customers AS c
    ON o.customer_id = c.customer_id
  WHERE o.order_status = 'delivered'
)
SELECT DATE_FORMAT(order_purchase_timestamp,'%Y-%m') AS month,
       CASE
         WHEN DATE_FORMAT(order_purchase_timestamp, '%Y-%m') =
         DATE_FORMAT(first_purchase, '%Y-%m')
         THEN 'new'
         ELSE 'old'
         END AS customer_type,
       COUNT(distinct order_id) AS order_count,
       COUNT(distinct customer_unique_id) AS customer_count
FROM first_orders  
WHERE order_purchase_timestamp >= '2017-01-01'
  AND order_purchase_timestamp < '2018-09-01'
GROUP BY month,customer_type
ORDER BY month ASC, customer_type ASC;


