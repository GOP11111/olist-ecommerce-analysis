-- ============================================================
-- Day 05 | 高频 SQL 5 题
--
-- 建议先做 Q1-Q3；Q4-Q5 有时间再继续。
-- 除题目另有说明外，客户身份用 customer_unique_id，
-- 订单范围用 2017-01-01 至 2018-08-31 的 delivered 订单。
-- ============================================================

USE olist;

-- ------------------------------------------------------------
-- Q1（重复记录 / GROUP BY + HAVING）
-- 找出 order_reviews 中同一个 order_id 出现多条评价记录的订单；
-- 这一题检查全部评价记录，不限制订单状态和时间。
-- 输出 order_id、review_count；
-- 按 review_count 降序、order_id 升序取前 20。
--
-- 提示：GROUP BY order_id 后用 HAVING COUNT(*) > 1。
-- 答案区：
SELECT order_id,
       COUNT(*) AS review_count
FROM order_reviews
GROUP BY order_id
HAVING COUNT(*) >1
ORDER BY review_count DESC, order_id ASC
LIMIT 20;
-- 

-- ------------------------------------------------------------
-- Q2（分组第 2 高 / DENSE_RANK）
-- 对每个客户州，找出成单 GMV 排名第 2 的客户。
-- 输出 state、customer_unique_id、gmv、rank_num；
-- 按 state、rank_num 排序。
--
-- 提示：
--   1. 先用 CTE 按 state + customer_unique_id 汇总 GMV；
--   2. 再用 DENSE_RANK() OVER (PARTITION BY state ORDER BY gmv DESC)；
--   3. 最后筛选 rank_num = 2。
-- 答案区：
WITH state_customer_gmv AS (
  SELECT
    c.customer_state AS state,
    c.customer_unique_id,
    SUM(oi.price) AS gmv
  FROM orders AS o
  JOIN order_items AS oi
    ON oi.order_id = o.order_id
  JOIN customers AS c
    ON o.customer_id = c.customer_id
  WHERE o.order_status = 'delivered'
    AND o.order_purchase_timestamp >= '2017-01-01'
    AND o.order_purchase_timestamp < '2018-09-01'
  GROUP BY c.customer_state, c.customer_unique_id
),
ranked AS (
  SELECT
    state,
    customer_unique_id,
    gmv,
    DENSE_RANK() OVER (
      PARTITION BY state
      ORDER BY gmv DESC
    ) AS rank_num
  FROM state_customer_gmv
)
SELECT
  state,
  customer_unique_id,
  gmv,
  rank_num
FROM ranked
WHERE rank_num = 2
ORDER BY state ASC, rank_num ASC;

--

-- ------------------------------------------------------------
-- Q3（连续月份 / LAG）
-- 在 2017-01 至 2018-08 的 delivered 订单中，
-- 找出客户在相邻两个自然月都有订单的记录。
-- 输出 customer_unique_id、prev_month、current_month；
-- 按 customer_unique_id、current_month 升序取前 20 行。
--
-- 提示：
--   1. 先按客户 + 月份去重，得到 customer_months；
--   2. 用 LAG(month) OVER (PARTITION BY customer_unique_id ORDER BY month)；
--   3. 判断两个月份是否相邻，可用 PERIOD_DIFF(YYYYMM, YYYYMM) = 1，
--      或用 YEAR/MONTH 计算月份序号。
-- 答案区：
WITH customer_months AS (
  SELECT DISTINCT
    c.customer_unique_id,
    DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS month,
    DATE_FORMAT(o.order_purchase_timestamp, '%Y%m') AS month_num
  FROM orders AS o
  JOIN customers AS c
    ON o.customer_id = c.customer_id
  WHERE o.order_status = 'delivered'
    AND o.order_purchase_timestamp >= '2017-01-01'
    AND o.order_purchase_timestamp < '2018-09-01'
),
with_prev AS (
  SELECT
    customer_unique_id,
    month AS current_month,
    month_num AS current_month_num,
    LAG(month) OVER (
      PARTITION BY customer_unique_id
      ORDER BY month_num
    ) AS prev_month,
    LAG(month_num) OVER (
      PARTITION BY customer_unique_id
      ORDER BY month_num
    ) AS prev_month_num
  FROM customer_months
)
SELECT
  customer_unique_id,
  prev_month,
  current_month
FROM with_prev
WHERE prev_month_num IS NOT NULL
  AND PERIOD_DIFF(current_month_num, prev_month_num) = 1
ORDER BY customer_unique_id ASC,
         current_month ASC
LIMIT 20;
--

-- ------------------------------------------------------------
-- Q4（A 但非 B / 条件聚合 + HAVING）
-- 找出买过 health_beauty、但从未买过 bed_bath_table 的客户。
-- 统一使用英文品类名（通过 translation 表）；
-- 只统计上述分析期内 delivered 订单。
-- 输出 customer_unique_id，按 customer_unique_id 升序取前 20 行。
--
-- 提示：
--   1. orders → order_items → products → translation；
--   2. 按 customer_unique_id 分组；
--   3. 用 SUM(CASE WHEN category = '...' THEN 1 ELSE 0 END) 判断是否买过；
--   4. 也可以用 EXISTS / NOT EXISTS 写，但先试试条件聚合。
-- 答案区：
SELECT  c.customer_unique_id
FROM orders AS o
JOIN customers AS c
  ON o.customer_id = c.customer_id
JOIN order_items AS oi
  ON o.order_id = oi.order_id
JOIN products AS p
  ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation AS t
  ON p.product_category_name = t.product_category_name
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp < '2018-09-01'
GROUP BY c.customer_unique_id
HAVING SUM(CASE WHEN t.product_category_name_english = 'health_beauty' 
                THEN 1 ELSE 0 END) > 0
   AND SUM(CASE WHEN t.product_category_name_english = 'bed_bath_table' 
                THEN 1 ELSE 0 END) = 0
ORDER BY c.customer_unique_id ASC
LIMIT 20;
--

-- ------------------------------------------------------------
-- Q5（帕累托 / SUM OVER）
-- 统计 2017-01 至 2018-08 全期 GMV Top 10 品类，
-- 输出 category、gmv、share_of_total_pct、
-- cumulative_share_pct（按 GMV 从高到低的累计占比）。
-- 品类名缺失时回退葡语名或 'unknown'；
-- 结果按 GMV 降序取前 10。
--
-- 提示：
--   1. 先用 CTE 算每个品类的 GMV；
--   2. 再在 CTE/外层使用 SUM(gmv) OVER () 和
--      SUM(gmv) OVER (ORDER BY gmv DESC, category ASC)；
--   3. 累计占比要基于全部品类计算完再取前 10，不能先 LIMIT 10。
-- 答案区：
WITH gmv AS (
    SELECT COALESCE(t.product_category_name_english,p.product_category_name,'unknown') AS category,
    SUM(oi.price) AS gmv
    FROM orders AS o
  JOIN order_items AS oi
    ON o.order_id = oi.order_id
  JOIN products AS p
    ON oi.product_id = p.product_id
  LEFT JOIN product_category_name_translation AS t
    ON p.product_category_name = t.product_category_name
  WHERE o.order_status = 'delivered'
    AND o.order_purchase_timestamp >= '2017-01-01'
    AND o.order_purchase_timestamp < '2018-09-01'
  GROUP BY COALESCE(t.product_category_name_english,p.product_category_name,'unknown')
),shares AS (
  SELECT
    category,
    gmv,
    ROUND(gmv / NULLIF(SUM(gmv) OVER (), 0) * 100,2) AS share_of_total_pct,
    ROUND(SUM(gmv) OVER (ORDER BY gmv DESC, category ASC)/ NULLIF(SUM(gmv) OVER (), 0) * 100,2) AS cumulative_share_pct
  FROM gmv
)
SELECT
  category,
  gmv,
  share_of_total_pct,
  cumulative_share_pct
FROM shares
ORDER BY gmv DESC, category ASC
LIMIT 10;

--
