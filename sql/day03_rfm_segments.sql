-- ============================================================
-- Day 3 项目 | RFM 客户分层汇总
--
-- 范围：2017-01-01 至 2018-08-31 的 delivered 订单。
-- 快照日：2018-09-01（用来计算 Recency）。
--
-- 每个客户先计算：
--   - recency_days：距 2018-09-01 有多少天；最近一单越新，值越小
--   - frequency：成交订单数
--   - monetary：商品成交额（order_items.price 之和，不含运费）
--
-- 打分：NTILE(5)，1-5 分，5 分最好：
--   - r_score = NTILE(5) OVER (ORDER BY recency_days DESC)
--   - f_score = NTILE(5) OVER (ORDER BY frequency ASC)
--   - m_score = NTILE(5) OVER (ORDER BY monetary ASC)
--
-- 分层规则（按 CASE 的先后顺序匹配，简化版）：
--   high_value            : r_score >= 4 且 f_score >= 4 且 m_score >= 4
--   at_risk_high_value    : r_score <= 2 且 f_score >= 4 且 m_score >= 4
--   new_or_potential      : r_score >= 4 且 f_score <= 2
--   churn_risk            : r_score <= 2 且 f_score <= 2
--   general               : 其他
--
-- 最终按 segment 汇总，输出：
--   segment、customer_count、customer_share_pct、
--   avg_recency_days、avg_frequency、avg_monetary
--   按 customer_count 降序、segment 升序；比率保留 2 位小数。
--
-- 提示：
--   1. 先在 CTE 里按 customer_unique_id 聚合出 recency_days / frequency / monetary。
--   2. 在下一层 CTE 里用 NTILE 打分；窗口别名不能在同一层 SELECT 里被 CASE 直接引用。
--   3. 再下一层 CTE 用 CASE 生成 segment；最后按 segment 聚合。
--   4. customer_share_pct 可以用 SUM(COUNT(*)) OVER () 做分母。
--   5. frequency 用 COUNT(DISTINCT order_id)，不要数订单明细行。
--   6. 一个客户只有一行指标，再打分，最后汇总；不要把打分和分组混在同一层。
--
-- 答案区：
--

USE olist;

-- 在这里写你的查询：
WITH customer_metrics AS (
  SELECT
    c.customer_unique_id,
    DATEDIFF('2018-09-01',
             MAX(o.order_purchase_timestamp)) AS recency_days,
    COUNT(DISTINCT o.order_id) AS frequency,
    SUM(oi.price) AS monetary
  FROM orders AS o
  JOIN customers AS c
    ON c.customer_id = o.customer_id
  JOIN order_items AS oi
    ON oi.order_id = o.order_id
  WHERE o.order_status = 'delivered'
    AND o.order_purchase_timestamp >= '2017-01-01'
    AND o.order_purchase_timestamp < '2018-09-01'
  GROUP BY c.customer_unique_id
),
rfm_scores AS (
  SELECT
    customer_unique_id,
    recency_days,
    frequency,
    monetary,
    NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
    NTILE(5) OVER (ORDER BY frequency ASC) AS f_score,
    NTILE(5) OVER (ORDER BY monetary ASC) AS m_score
  FROM customer_metrics
),
rfm_labeled AS (
  SELECT
    *,
    CASE
      WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4
        THEN 'high_value'
      WHEN r_score <= 2 AND f_score >= 4 AND m_score >= 4
        THEN 'at_risk_high_value'
      WHEN r_score >= 4 AND f_score <= 2
        THEN 'new_or_potential'
      WHEN r_score <= 2 AND f_score <= 2
        THEN 'churn_risk'
      ELSE 'general'
    END AS segment
  FROM rfm_scores
)
SELECT
  segment,
  COUNT(*) AS customer_count,
  ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 2) AS customer_share_pct,
  ROUND(AVG(recency_days), 1) AS avg_recency_days,
  ROUND(AVG(frequency), 2) AS avg_frequency,
  ROUND(AVG(monetary), 2) AS avg_monetary
FROM rfm_labeled
GROUP BY segment
ORDER BY customer_count DESC, segment ASC;