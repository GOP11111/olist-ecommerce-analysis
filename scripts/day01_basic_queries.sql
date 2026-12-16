-- ============================================================
-- Day 01 | 基础 SQL 8 题（先自己写，再看提示）
--
-- 使用前：
--   1. 在 Workbench 打开本文件，先执行一次 USE olist;
--   2. 每题在“答案区”写 SQL；
--   3. 把鼠标放在你写的那条 SELECT 里面，按 Ctrl+Enter 执行当前语句；
--   4. 不要用 Ctrl+Shift+Enter 执行包含未完成题目的整个文件；
--   5. 卡住超过 15 分钟再问。
--
-- 规则：先写再看答案；每题完成后用一句话解释“每一步在干什么”。
-- 提交时发我：8 条 SQL + 关键结果（或截图）+ 实际用时 + 卡点。
-- ============================================================

USE olist;

-- 热身（可选）：确认连对了库
-- SELECT COUNT(*) AS orders_count FROM orders;  -- 应为 99441

-- ------------------------------------------------------------
-- Q1（SELECT / ORDER BY / LIMIT）
-- 从 order_items 中找出价格最高的 10 条订单明细，
-- 输出 order_id、order_item_id、product_id、price；
-- 按 price 从高到低，价格相同时按 order_id 升序，再按 order_item_id 升序。
--
-- 提示：一条订单里可以有多件商品，所以这里看的是“订单明细”而不是“订单”。
-- 答案区：
SELECT price, order_id, order_item_id, product_id FROM order_items
order by price DESC, order_id ASC, order_item_id ASC
LIMIT 10;
-- 多重排序选前10价格

-- ------------------------------------------------------------
-- Q2（WHERE）
-- 统计 orders 中“2018 年下单”（按 order_purchase_timestamp 判断）
-- 且 order_status = 'delivered' 的订单数量。
-- 用日期范围写法：>= '2018-01-01' 且 < '2019-01-01'，
-- 输出列命名为 delivered_orders_2018。
--
-- 提示：WHERE 在聚合之前过滤行；COUNT(*) 数行。
-- 答案区：
SELECT COUNT(*) AS delivered_orders_2018
FROM orders
where order_purchase_timestamp >= '2018-01-01'
  AND order_purchase_timestamp < '2019-01-01'
  AND order_status = 'delivered';
-- 以列的形式输出符合特定要求的数据

-- ------------------------------------------------------------
-- Q3（DISTINCT）
-- 查询 orders 中出现过哪些 order_status（去重），
-- 按 order_status 字母升序输出。
--
-- 提示：DISTINCT 作用于整个 SELECT 结果行。
-- 答案区：
SELECT DISTINCT order_status
FROM orders
ORDER BY order_status ASC;
-- 输出去重且排序后的特定列

-- ------------------------------------------------------------
-- Q4（GROUP BY / COUNT / ORDER BY / LIMIT）
-- 统计每个客户州（customer_state）的客户数；
-- 输出 state 和 customer_count；
-- 按 customer_count 从多到少取前 10，数量相同时按 state 升序。
--
-- 提示：GROUP BY 后，每个州是一行；SELECT 里只放分组列和聚合。
-- 答案区：
SELECT customer_state AS state, COUNT(*) AS customer_count
FROM customers
GROUP BY customer_state
ORDER BY customer_count DESC, state ASC
LIMIT 10;
-- 分组重命名排序取前十

-- ------------------------------------------------------------
-- Q5（GROUP BY / HAVING）
-- 统计每个客户州的客户数，只保留客户数 > 3000 的州，
-- 输出 state 和 customer_count，按 customer_count 从多到少输出。
--
-- 提示：过滤“组”要用 HAVING；想清楚它和 Q4 的区别。
-- 答案区：
SELECT customer_state AS state, COUNT(customer_state) AS customer_count
FROM customers
GROUP BY customer_state
HAVING COUNT(*) >3000
ORDER BY customer_count DESC;

--

-- ------------------------------------------------------------
-- Q6（NULL / COUNT(*) vs COUNT(column)）
-- 在一个查询里输出：
--   1) total_orders：订单总数
--   2) delivered_date_not_null：order_delivered_customer_date 非空的订单数
--   3) delivered_date_null：order_delivered_customer_date 为空的订单数
--
-- 提示：COUNT(column) 不会统计 NULL；空值判断不能用 = NULL。
-- 答案区：
SELECT COUNT(*) AS total_orders, 
       COUNT(order_delivered_customer_date) AS delivered_date_not_null, 
       COUNT(*)-count(order_delivered_customer_date) AS delivered_date_null
FROM orders;
-- 输出有送达日期

-- ------------------------------------------------------------
-- Q7（COUNT DISTINCT）
-- 在一个查询里输出：
--   1) customer_rows：customers 表的总记录数
--   2) distinct_customers：不同的 customer_unique_id 数量
--   3) difference：以上两者之差
--
-- 提示：customer_id 是订单级别的客户标识，customer_unique_id 才是“真人客户”。
--       想一下：差值说明 Olist 里发生了什么业务现象？
--       注意：这个差值不是“复购人数”，而是多出来的客户记录数。
-- 答案区：
SELECT COUNT(*) AS customer_rows,
       COUNT(distinct customer_unique_id) AS distinct_customers,
       COUNT(*)- COUNT(distinct customer_unique_id) AS difference
FROM customers;
-- 输出客户购买情况，可说明客户回购订单数

-- ------------------------------------------------------------
-- Q8（WHERE + GROUP BY + HAVING 综合）
-- 统计 2017 年下单（按 order_purchase_timestamp 判断）的订单，按 order_status 分组，
-- 只保留订单数 > 1000 的状态，按订单数降序输出；
-- 输出 order_status 和 order_count。
--
-- 提示：先用 WHERE 限定 2017 年，再 GROUP BY；HAVING 过滤分组结果。
-- 答案区：
SELECT order_status,
       COUNT(order_id) AS order_count
FROM orders
WHERE order_purchase_timestamp >= '2017-01-01'
  AND order_purchase_timestamp < '2018-01-01'
GROUP BY order_status
HAVING COUNT(order_id) > 1000
ORDER BY order_count DESC;
--
