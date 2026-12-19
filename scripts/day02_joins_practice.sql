-- ============================================================
-- Day 02 | JOIN 8 题（先自己写）
--
-- 使用前：
--   1. 在 Workbench 打开本文件，先执行 USE olist;
--   2. 每题在“答案区”写 SQL；
--   3. 鼠标放在 SELECT 内部，按 Ctrl+Enter 执行当前语句；
--   4. 不要把没写完的整个文件一起执行。
--
-- 统一口径：除非题目另有说明，均为 2017-01-01 至 2018-08-31
-- 的 delivered 订单；GMV 取 order_items.price，不含运费。
--
-- 时间不够时先做 Q1-Q4。提交时发我：SQL、关键结果或截图、卡点。
-- ============================================================

USE olist;

-- ------------------------------------------------------------
-- Q1（INNER JOIN / COUNT DISTINCT）
-- 统计每个客户州在交付订单中涉及的独立客户数：
-- 输出 state、customer_count；
-- 按 customer_count 降序、state 升序，取前 10。
--
-- 提示：真实客户标识是 customer_unique_id，不是 customer_id。
-- 答案区：
SELECT c.customer_state AS state,
       COUNT(distinct customer_unique_id) AS customer_count
FROM customers AS c
JOIN orders AS o
  ON c.customer_id = o.customer_id
WHERE order_status = 'delivered'
  AND order_purchase_timestamp >= '2017-01-01'
  AND order_purchase_timestamp < '2018-09-01'
GROUP BY state 
ORDER BY customer_count DESC,state ASC
LIMIT 10;
--

-- ------------------------------------------------------------
-- Q2（LEFT JOIN / 缺失匹配）
-- 统计交付订单中没有任何评价记录的订单数量。
-- 输出列名：unreviewed_orders。
--
-- 提示：从 orders 出发 LEFT JOIN order_reviews；没有匹配时右表为 NULL。
-- 答案区：
SELECT COUNT(o.order_id) AS unreviewed_orders
FROM orders AS o
LEFT JOIN order_reviews AS ore
  ON o.order_id = ore.order_id
WHERE order_status = 'delivered'
  AND order_purchase_timestamp >= '2017-01-01'
  AND order_purchase_timestamp < '2018-09-01'
  AND ore.review_id IS NULL;
--

-- ------------------------------------------------------------
-- Q3（多表 JOIN）
-- 按卖家所在州统计交付订单的订单数和 GMV，取 GMV 前 5。
-- 输出 seller_state、order_count、gmv。
--
-- 提示：orders → order_items → sellers。
-- 答案区：
SELECT s.seller_state,
       COUNT(DISTINCT o.order_id) AS order_count,
       SUM(oi.price) AS gmv
FROM orders AS o
JOIN order_items AS oi
  ON o.order_id = oi.order_id
JOIN sellers AS s 
  ON oi.seller_id = s.seller_id
WHERE order_status = 'delivered'
  AND order_purchase_timestamp >= '2017-01-01'
  AND order_purchase_timestamp < '2018-09-01'
GROUP BY s.seller_state
ORDER BY gmv DESC
LIMIT 5;
--

-- ------------------------------------------------------------
-- Q4（fan-out / GROUP BY / HAVING）
-- 找出交付订单中商品件数 > 3 的订单，取件数最多的前 10 个。
-- 输出 order_id、item_count；按 item_count 降序、order_id 升序。
--
-- 提示：按 order_id 分组后，HAVING COUNT(*) > 3。
-- 答案区：
SELECT o.order_id, 
       COUNT(*) AS item_count
FROM orders AS o
JOIN order_items AS oi
  ON o.order_id = oi.order_id
WHERE order_status = 'delivered'
  AND order_purchase_timestamp >= '2017-01-01'
  AND order_purchase_timestamp < '2018-09-01'
GROUP BY o.order_id
HAVING COUNT(*) > 3
ORDER BY item_count DESC, order_id ASC
LIMIT 10;
--

-- ------------------------------------------------------------
-- Q5（月份 + 独立客户数）
-- 统计 2018 年 1-8 月每个月的交付订单数和独立客户数。
-- 输出 month（YYYY-MM）、order_count、customer_count；
-- 按月份升序。
--
-- 提示：DATE_FORMAT；订单数用 COUNT(DISTINCT o.order_id)，
-- 独立客户数用 COUNT(DISTINCT c.customer_unique_id)。
-- 答案区：
SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS month,
       COUNT(distinct o.order_id) AS order_count,
       COUNT(distinct c.customer_unique_id) AS customer_count
FROM orders AS o
JOIN customers AS c
  ON o.customer_id = c.customer_id
WHERE order_status = 'delivered'
  AND order_purchase_timestamp >= '2018-01-01'
  AND order_purchase_timestamp < '2018-09-01'
GROUP BY month
ORDER BY month ASC;
--

-- ------------------------------------------------------------
-- Q6（LEFT JOIN 找缺失翻译）
-- 找出 products 中在英文翻译表里找不到匹配的葡语品类名（去重）。
-- 输出 product_category_name。
--
-- 提示：products LEFT JOIN product_category_name_translation；
-- 用 IS NULL 找未匹配项，并排除 product_category_name 本身为 NULL 的记录。
-- 答案区:
SELECT distinct p.product_category_name 
FROM products AS p
LEFT JOIN product_category_name_translation AS t
  ON p.product_category_name = t.product_category_name
WHERE p.product_category_name IS NOT NULL
  AND t.product_category_name IS NULL;
--

-- ------------------------------------------------------------
-- Q7（自连接）
-- 找出同一订单中一起购买的两个不同商品（product_id），列出前 10 对。
-- 输出 order_id、product_1、product_2。
--
-- 提示：order_items 用两个别名 a、b；连接条件包括同一 order_id，
-- 并用 a.product_id < b.product_id 避免同一对出现两次。
-- 答案区：
SELECT a.order_id, a.product_id AS product_1,b.product_id AS product_2
FROM order_items AS a
JOIN order_items AS b
  ON a.order_id = b.order_id
 AND a.product_id < b.product_id
GROUP BY a.order_id, product_1,product_2
ORDER BY a.order_id, product_1, product_2
LIMIT 10;
--

-- ------------------------------------------------------------
-- Q8（LEFT JOIN + fan-out 综合）
-- 按客户州统计交付订单数，以及其中有至少一条评价的订单数，
-- 取订单数前 10。
-- 输出 state、order_count、reviewed_orders；按订单数降序、state 升序。
--
-- 提示：orders → customers；orders LEFT JOIN order_reviews。
-- 两个计数都要 COUNT(DISTINCT ...)，因为评价可能一单多条。
-- 答案区：
SELECT c.customer_state AS state, 
       COUNT(distinct o.order_id) AS order_count,
       COUNT(distinct r.order_id) AS reviewed_orders
FROM orders AS o
JOIN customers AS c
  ON o.customer_id = c.customer_id
LEFT JOIN order_reviews AS r
  ON o.order_id = r.order_id
WHERE order_status = 'delivered'
  AND order_purchase_timestamp >= '2017-01-01'
  AND order_purchase_timestamp < '2018-09-01'
GROUP BY state 
ORDER BY order_count DESC, state ASC
LIMIT 10;
--
