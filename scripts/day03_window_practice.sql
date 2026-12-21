-- ============================================================
-- Day 03 | 窗口函数 8 题（先自己写）
--
-- 客户身份统一用 customers.customer_unique_id。
-- 每题的数据范围以题目为准；GMV 均取 order_items.price，不含运费。
--
-- 建议先做 Q1-Q4，时间允许再做 Q5-Q8。
-- 提交时发我：SQL、关键结果或截图、卡点。
-- ============================================================

USE olist;

-- ------------------------------------------------------------
-- Q1（ROW_NUMBER）
-- 基于全部 delivered 订单，为每个客户的订单按下单时间升序编号，
-- 只保留每个客户的第一笔订单（rn = 1）。
-- 输出 customer_unique_id、order_id、order_purchase_timestamp；
-- 按下单时间升序取前 10 行。
--
-- 提示：先写 CTE 用 ROW_NUMBER() OVER (PARTITION BY ... ORDER BY ...)，
-- 再在外层筛选 rn = 1。
-- 答案区：
WITH rank_order AS (
    SELECT c.customer_id,
           o.order_id,
           o.order_purchase_timestamp,
           ROW_NUMBER() OVER (
            PARTITION BY c.customer_unique_id
            ORDER BY o.order_purchase_timestamp ASC
           ) AS order_num,
           o.order_status,
           c.customer_unique_id
    FROM orders AS o
    JOIN customers AS c
      ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
)
SELECT customer_unique_id,
       order_id,
       order_purchase_timestamp
FROM rank_order
WHERE order_num = 1
ORDER BY order_purchase_timestamp ASC
LIMIT 10;

--

-- ------------------------------------------------------------
-- Q2（RANK / DENSE_RANK）
-- 在 2017-01-01 至 2018-08-31 的 delivered 订单中，
-- 统计每个客户的成交订单数，并对订单数从高到低排名。
-- 输出 customer_unique_id、order_count、rank_num、dense_rank_num；
-- 取订单数最多的前 20 个客户，订单数相同按 customer_unique_id 升序。
--
-- 提示：先按客户聚合出 order_count，再使用 RANK() 和 DENSE_RANK()；
-- 注意窗口函数和 GROUP BY 的先后关系，必要时用 CTE 分层。
-- 答案区：
WITH rank_customer AS (
    SELECT c.customer_unique_id,
           COUNT(distinct order_id) AS order_count
    FROM orders AS o
    JOIN customers AS c
      ON o.customer_id = c.customer_id
    WHERE order_status = 'delivered'
      AND order_purchase_timestamp >= '2017-01-01'
      AND order_purchase_timestamp < '2018-09-01'
    GROUP BY c.customer_unique_id
)
SELECT customer_unique_id,
       order_count,
       RANK() OVER (
         ORDER BY order_count DESC
       ) AS rank_num,
       DENSE_RANK() OVER (
         ORDER BY order_count DESC
       ) AS dense_rank_num
FROM rank_customer
ORDER BY order_count DESC, customer_unique_id ASC
LIMIT 20;
--

-- ------------------------------------------------------------
-- Q3（LAG / LEAD）
-- 对每个客户的全部 delivered 订单按时间排序，
-- 显示每一单的上一单 order_id、下一单 order_id，
-- 以及距上一单的天数。
-- 输出 customer_unique_id、order_id、order_purchase_timestamp、
-- prev_order_id、next_order_id、days_since_prev；
-- 只保留有上一单或下一单的订单，按 customer_unique_id、
-- order_purchase_timestamp 升序取前 20 行。
--
-- 提示：用 LAG / LEAD 取相邻订单；日期差用 DATEDIFF(当前时间, 上一单时间)；
-- 过滤窗口结果需要外层查询。
-- 答案区：
WITH rank_order AS (
    SELECT o.order_id,
           o.order_purchase_timestamp,         
           c.customer_unique_id,
           LAG(order_id) OVER (PARTITION BY customer_unique_id
                           ORDER BY  order_purchase_timestamp ASC) AS prev_order_id,
           LEAD(order_id) OVER (PARTITION BY customer_unique_id
                            ORDER BY o.order_purchase_timestamp ASC) AS next_order_id,
           LAG(o.order_purchase_timestamp) OVER (
                            PARTITION BY c.customer_unique_id
                            ORDER BY o.order_purchase_timestamp ASC, o.order_id ASC
                            ) AS prev_order_timestamp
    FROM orders AS o
    JOIN customers AS c
      ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
)
SELECT customer_unique_id,
       order_id,
       prev_order_id,
       next_order_id,
       order_purchase_timestamp,
       DATEDIFF(order_purchase_timestamp,prev_order_timestamp) AS days_since_prev
FROM rank_order
WHERE prev_order_id IS NOT NULL
   OR next_order_id IS NOT NULL
ORDER BY customer_unique_id ASC ,order_purchase_timestamp ASC
LIMIT 20;   
--

-- ------------------------------------------------------------
-- Q4（SUM OVER）
-- 计算 2017-01 至 2018-08 每个月的 GMV，以及从 2017-01 开始的累计 GMV。
-- 输出 month、gmv、cumulative_gmv，按月份升序。
--
-- 提示：先用 CTE 算月度 GMV，再用 SUM(gmv) OVER (ORDER BY month)。
-- 答案区：
WITH monthly_gmv AS (
    SELECT DATE_FORMAT(o.order_purchase_timestamp,'%Y-%m') AS month,
           SUM(oi.price) AS gmv
    FROM orders AS o
    JOIN order_items AS oi
      ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp < '2018-09-01'
    GROUP BY month
)
SELECT month,
       gmv,
       SUM(gmv) OVER (order BY month) AS cumulative_gmv
FROM monthly_gmv
GROUP BY month,gmv
order BY month asc;
--

-- ------------------------------------------------------------
-- Q5（分组 TopN：每月 GMV 前 3 品类）
-- 统计 2018 年 1-8 月每个月 GMV 最高的 3 个品类；
-- 品类英文名缺失时回退葡语名或 'unknown'。
-- 输出 month、category、gmv、rn；按 month、rn 升序。
--
-- 提示：先算 month × category 的 GMV，再用
-- ROW_NUMBER() OVER (PARTITION BY month ORDER BY gmv DESC)；
-- 最后筛选 rn <= 3。
-- 答案区：
WITH monthly_gmv_top AS (
    SELECT DATE_FORMAT(o.order_purchase_timestamp,'%Y-%m') AS month,
           SUM(oi.price) AS gmv,
           COALESCE(pc.product_category_name_english, p.product_category_name, 'unknown') AS category
           FROM products AS p
           LEFT JOIN product_category_name_translation AS pc
             ON p.product_category_name = pc.product_category_name
           JOIN order_items AS oi
             ON p.product_id = oi.product_id
           JOIN orders AS o
             ON oi.order_id = o.order_id
           WHERE o.order_purchase_timestamp >= '2018-01-01'
             AND o.order_purchase_timestamp < '2018-09-01'
             AND o.order_status = 'delivered'
           GROUP BY month,category
),
     ranked AS (
        SELECT  month,
                gmv, 
                category,
                ROW_NUMBER() OVER (
                  PARTITION BY month 
                  ORDER BY gmv DESC
                ) AS rn
        FROM  monthly_gmv_top
     )
SELECT month,
       category,
       gmv,
       rn
FROM ranked
WHERE rn <= 3
ORDER BY month ASC, rn ASC;
       
--

-- ------------------------------------------------------------
-- Q6（分组 TopN：每州 GMV 前 3 客户）
-- 统计 2017-01 至 2018-08 每个客户州 GMV 最高的 3 个客户；
-- 输出 state、customer_unique_id、gmv、rn；按 state、rn 升序。
--
-- 提示：先算 state × customer 的 GMV，再用
-- ROW_NUMBER() OVER (PARTITION BY state ORDER BY gmv DESC)；
-- 最后筛选 rn <= 3。
-- 答案区：
WITH state_gmv_customer AS (
    SELECT SUM(oi.price) AS gmv,
           c.customer_state as state,
           c.customer_unique_id
    FROM orders AS o
    JOIN order_items AS oi
      ON o.order_id = oi.order_id
    JOIN customers AS c
      ON o.customer_id = c.customer_id
    WHERE o.order_purchase_timestamp >= '2017-01-01'
        AND o.order_purchase_timestamp < '2018-09-01'
        AND o.order_status = 'delivered'
    GROUP BY c.customer_state,c.customer_unique_id
),
    ranked AS (
    SELECT gmv,
           state,
           customer_unique_id,
           ROW_NUMBER() OVER (
                  PARTITION BY state
                  ORDER BY gmv DESC
                ) AS rn
    FROM state_gmv_customer
    )
SELECT state,
       customer_unique_id,
       gmv,
       rn 
FROM ranked
WHERE rn <= 3
ORDER BY state ASC, rn ASC;
--

-- ------------------------------------------------------------
-- Q7（LAG 做环比）
-- 计算 2017-01 至 2018-08 每月 GMV 的环比增长率。
-- 输出 month、gmv、prev_gmv、mom_growth_pct；
-- 2017-01 没有上月数据，prev_gmv 和 mom_growth_pct 保留 NULL；
-- 按月份升序。
--
-- 提示：先算月度 GMV，再用 LAG(gmv) OVER (ORDER BY month)；
-- 增长率 = (gmv - prev_gmv) / prev_gmv * 100，保留 2 位小数。
-- 答案区：
WITH monthly_gmv AS (
    SELECT DATE_FORMAT(o.order_purchase_timestamp,'%Y-%m') AS month,
           SUM(oi.price) AS gmv
    FROM orders AS o
    JOIN order_items AS oi
      ON o.order_id = oi.order_id
    WHERE o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp < '2018-09-01'
      AND o.order_status = 'delivered'
    GROUP BY month
),
     rate AS (
    SELECT month,
           gmv,
           LAG(gmv) OVER (
            ORDER BY month 
           ) AS prev_gmv
    FROM monthly_gmv 
     )
    SELECT month,
           gmv,
           prev_gmv,
           ROUND((gmv - prev_gmv)/ nullif(prev_gmv,0)*100,2) AS mom_growth_pct
    FROM rate
    ORDER BY month ASC;

--

-- ------------------------------------------------------------
-- Q8（LAG + 聚合：平均复购间隔）
-- 基于全部 delivered 订单，计算每个有至少两笔订单的客户的平均下单间隔天数，
-- 取平均间隔最短的前 10 个客户。
-- 输出 customer_unique_id、avg_days_between；
-- 按 avg_days_between 升序、customer_unique_id 升序。
--
-- 提示：先按客户用 LAG 取上一单时间；过滤掉第一单；再 AVG(DATEDIFF(...))。
-- 答案区：
WITH pre_time AS (
    SELECT c.customer_unique_id,
           o.order_id,
           o.order_purchase_timestamp,
           LAG(o.order_purchase_timestamp) OVER (
            PARTITION BY c.customer_unique_id
            ORDER BY o.order_purchase_timestamp ASC, o.order_id ASC
           ) AS pre_order_time
    FROM orders AS o
    JOIN customers AS c
      ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
),
    time_between AS (
    SELECT customer_unique_id,
           DATEDIFF(order_purchase_timestamp,pre_order_time) AS days_between
    FROM pre_time
    WHERE pre_order_time IS NOT NULL
    )
SELECT customer_unique_id,
       AVG(days_between) AS avg_days_between
FROM time_between
GROUP BY customer_unique_id
ORDER BY avg_days_between ASC,
         customer_unique_id ASC
LIMIT 10;
--
