-- ============================================================
-- Day 4 项目 | 交付延迟与评价对比
--
-- 范围：2017-01-01 至 2018-08-31、delivered 且实际送达时间非空。
-- 输出：
--   delivery_status：'late' / 'on_time'
--   order_count：订单数
--   avg_delivery_days：平均配送天数
--   reviewed_orders：有评价的订单数
--   avg_review_score：订单级平均评分
--   low_review_rate_pct：低评分订单（订单平均分 <= 2）/ 有评价订单数 * 100
-- 结果按 delivery_status 升序。
--
-- 提示：
--   1. 先用 CTE 按 order_id 聚合 order_reviews：AVG(review_score)，
--      这样每个订单只有一行评价，避免 fan-out。
--   2. 再取出 delivered 订单，计算 delivery_days 和 delivery_status。
--   3. 用 LEFT JOIN 关联订单级评价，保留没有评价的订单。
--   4. 最后按 delivery_status 分组；评价指标的分母是 COUNT(review_score)。
--
-- 答案区：
--

USE olist;

-- 在这里写你的查询：
WITH order_reviews_agg AS (
  SELECT
    order_id,
    AVG(review_score) AS avg_review_score
  FROM order_reviews
  GROUP BY order_id
),
delivered_orders AS (
  SELECT
    o.order_id,
    DATEDIFF(o.order_delivered_customer_date, o.order_purchase_timestamp) AS delivery_days,
    CASE
      WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 'late'
      ELSE 'on_time'
    END AS delivery_status
  FROM orders AS o
  WHERE o.order_status = 'delivered'
    AND o.order_delivered_customer_date IS NOT NULL
    AND o.order_purchase_timestamp >= '2017-01-01'
    AND o.order_purchase_timestamp < '2018-09-01'
)
SELECT
  d.delivery_status,
  COUNT(*) AS order_count,
  ROUND(AVG(d.delivery_days), 2) AS avg_delivery_days,
  COUNT(r.avg_review_score) AS reviewed_orders,
  ROUND(AVG(r.avg_review_score), 2) AS avg_review_score,
  ROUND(
    COUNT(CASE WHEN r.avg_review_score <= 2 THEN 1 END)
    / NULLIF(COUNT(r.avg_review_score), 0) * 100,
    2
  ) AS low_review_rate_pct
FROM delivered_orders AS d
LEFT JOIN order_reviews_agg AS r
  ON d.order_id = r.order_id
GROUP BY d.delivery_status
ORDER BY d.delivery_status ASC;