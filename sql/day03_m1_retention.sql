-- ============================================================
-- Day 3 项目 | 客户月度留存（次月留存 M1）
--
-- 先做最常用的一个月留存：客户首单之后的下一个自然月，是否再次下单。
-- 之后如果需要，可以再扩展成 M1-M6 的留存矩阵。
--
-- 定义：
--   - 客户身份 = customers.customer_unique_id
--   - 首单 = 该客户在整个历史中最早的 delivered 订单
--   - cohort_month = 首单所在月份，格式 YYYY-MM
--   - 只分析 2017-01 至 2018-07 的 cohort，
--     因为 2018-08 的下一个月已经超出分析期
--   - retained_m1 = 该 cohort 中，在首单的下一个自然月
--     至少有一笔 delivered 订单的客户数
--   - m1_retention_pct = retained_m1 / cohort_size * 100
--
-- 目标输出：
--   cohort_month、cohort_size、retained_m1、m1_retention_pct
--   按 cohort_month 升序，比率保留 2 位小数。
--
-- 提示：
--   1. 先用 CTE 取出全部 delivered 订单，并 JOIN customers 得到 customer_unique_id。
--   2. 用 CTE 按 customer_unique_id 聚合出 first_order_ts；不要先用 2017-01 过滤。
--   3. cohort_month = DATE_FORMAT(first_order_ts, '%Y-%m')。
--   4. 下个月可以用 DATE_FORMAT(DATE_ADD(first_order_ts, INTERVAL 1 MONTH), '%Y-%m')。
--   5. cohort_size 用 COUNT(DISTINCT customer_unique_id) 计算。
--   6. 统计 retained_m1 时，用 LEFT JOIN 保留没有次月订单的客户，再用
--      COUNT(DISTINCT CASE WHEN 月份条件 THEN customer_unique_id END)。
--   7. 如果某个 cohort 的次月一笔订单都没有，retained_m1 应为 0。
--
-- 答案区：
--

USE olist;

-- 在这里写你的查询：
with delivered_o AS (
    SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS order_month,
           c.customer_unique_id,
            o.order_purchase_timestamp
    FROM orders AS o
    JOIN customers AS c
      ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
),
first_o AS (
    SELECT
      customer_unique_id,
      MIN(order_purchase_timestamp) AS first_order_ts
    FROM delivered_o
    GROUP BY customer_unique_id
),
cohorts AS (
    SELECT customer_unique_id,
           DATE_FORMAT(first_order_ts, '%Y-%m') AS cohort_month,
           DATE_FORMAT(DATE_ADD(first_order_ts, INTERVAL 1 MONTH), '%Y-%m') AS next_month
    FROM first_o
    WHERE DATE_FORMAT(first_order_ts, '%Y-%m') >= '2017-01'
      AND DATE_FORMAT(first_order_ts, '%Y-%m') <= '2018-07'
)
SELECT 
  co.cohort_month,
  COUNT(DISTINCT co.customer_unique_id) AS cohort_size,
  COUNT(DISTINCT CASE
    WHEN d.order_month = co.next_month 
    THEN co.customer_unique_id END) AS retained_m1,
  ROUND(COUNT(DISTINCT CASE
                         WHEN d.order_month = co.next_month 
                         THEN co.customer_unique_id END)/ COUNT(DISTINCT co.customer_unique_id) * 100,2) AS m1_retention_pct
FROM cohorts AS co
LEFT JOIN delivered_o AS d
  ON d.customer_unique_id = co.customer_unique_id
GROUP BY co.cohort_month
ORDER BY co.cohort_month ASC;

