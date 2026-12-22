-- ============================================================
-- Day 4 项目 | 核心 KPI：好评率
--
-- 口径（与 README 一致）：
--   - 分析期：2017-01-01 至 2018-08-31
--   - 订单状态：delivered
--   - 好评率 = review_score >= 4 的评价记录数 / 全部评价记录数 * 100
--   - 评价记录口径，不按订单去重
--
-- 输出：
--   review_records：评价记录数
--   good_review_rate_pct：好评率，保留 2 位小数
--   avg_review_score：平均评分，保留 2 位小数
--
-- 提示：
--   1. order_reviews JOIN orders，通过 order_id 关联。
--   2. 过滤 delivered 和分析期。
--   3. 好评记录用 SUM(CASE WHEN review_score >= 4 THEN 1 ELSE 0 END)。
--   4. 这里的 COUNT(*) 是评价记录数，不是订单数。
--
-- 答案区：
--

USE olist;

-- 在这里写你的查询：
SELECT
  COUNT(*) AS review_records,
  ROUND(
    SUM(CASE WHEN r.review_score >= 4 THEN 1 ELSE 0 END)/ NULLIF(COUNT(*), 0) * 100,2) 
    AS good_review_rate_pct,
  ROUND(AVG(r.review_score), 2) AS avg_review_score
FROM order_reviews AS r
JOIN orders AS o
  ON r.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp < '2018-09-01';
