-- ============================================================
-- Day 03 | RFM 10 分钟回写小测
--
-- 规则：
--   1. 不要看 day03_rfm_segments.sql 或之前给的完整 SQL；
--   2. 只写关键片段，不要求整段可运行；
--   3. 限时 10 分钟，写完发我。
--
-- 已知业务定义：
--   - 分析期：2017-01-01 至 2018-08-31 的 delivered 订单
--   - 客户身份：customers.customer_unique_id
--   - 快照日：2018-09-01
--   - R = 距快照日的天数，越小越好
--   - F = 成交订单数，越大越好
--   - M = 商品成交额（order_items.price 之和），越大越好
--   - 评分 1-5，5 分最好
--
-- 分层规则（按顺序匹配）：
--   high_value         : r_score >= 4 且 f_score >= 4 且 m_score >= 4
--   at_risk_high_value : r_score <= 2 且 f_score >= 4 且 m_score >= 4
--   new_or_potential   : r_score >= 4 且 f_score <= 2
--   churn_risk         : r_score <= 2 且 f_score <= 2
--   general            : 其他
-- ============================================================

USE olist;

-- ------------------------------------------------------------
-- Q1：写出 customer_metrics CTE 的核心
-- 需要：customer_unique_id、R/F/M 三列、JOIN、WHERE、GROUP BY。
--
-- 答案区：
SELECT c.customer_unique_id,
       DATEDIFF('2018-09-01',MAX(o.order_purchase_timestamp))as R,
       count(distinct o.order_id) as F,
       sum(oi.price) as M
FROM orders as o
JOIN customer as c
  ON o.customer_id = c.customer_id
JOIN order_items as oi
  ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp < '2018-09-01'
GROUP BY c.customer_unique_id;

--

-- ------------------------------------------------------------
-- Q2：写出 rfm_scores 中 R/F/M 三个 NTILE 表达式。
-- 要求 5 分最好，注意每个指标应该按什么方向排序。
--
-- 答案区：
nitile(5) over (order by R desc)
nitile(5) over (order by F asc)
nitile(5) over (order by R asc)
--

-- ------------------------------------------------------------
-- Q3：按上面的分层规则，写出 CASE 的 WHEN/THEN 顺序。
--
-- 答案区：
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
    END 
--

-- ------------------------------------------------------------
-- Q4：写出最外层汇总的核心列：
-- segment、customer_count、customer_share_pct、
-- avg_recency_days、avg_frequency、avg_monetary。
-- customer_share_pct = 该 segment 客户数 / 全部客户数 * 100。
--
-- 答案区：
  segment,
  COUNT(*) AS customer_count,
  ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 2) AS customer_share_pct,
  ROUND(AVG(recency_days), 1) AS avg_recency_days,
  ROUND(AVG(frequency), 2) AS avg_frequency,
  ROUND(AVG(monetary), 2) AS avg_monetary
--
