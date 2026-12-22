# Day 4 交付与评价专题

目标：比较准时与延迟订单的评价差异，并补齐 4 个核心 KPI 中的“好评率”。

## 1. 时间差

- 实际配送天数：`DATEDIFF(order_delivered_customer_date, order_purchase_timestamp)`
- 延迟天数：`DATEDIFF(order_delivered_customer_date, order_estimated_delivery_date)`
  - 正数：晚于预计送达时间；
  - 0 或负数：按时或提前。
- 延迟标记：

```sql
CASE
  WHEN order_delivered_customer_date > order_estimated_delivery_date THEN 'late'
  ELSE 'on_time'
END AS delivery_status
```

分析延迟时只保留 `delivered` 且 `order_delivered_customer_date IS NOT NULL` 的订单；没有实际送达时间的订单无法算配送时长。

## 2. 条件聚合

```sql
SUM(CASE WHEN 条件 THEN 1 ELSE 0 END) AS 满足条件的数量
```

比率再用这个数量除以相应的分母：

```sql
SUM(CASE WHEN review_score <= 2 THEN 1 ELSE 0 END) / COUNT(review_score) * 100
```

注意分母：如果某些订单没有评价，评价相关指标的分母应是“有评价的订单数”，不是所有订单数。

## 3. 先聚合评价，再 JOIN 订单

`order_reviews` 对一个订单可能有多条记录。直接 JOIN 订单后再统计，会把一个订单复制多行。

做法：先按订单聚合评价：

```sql
WITH reviews_by_order AS (
  SELECT order_id, AVG(review_score) AS review_score
  FROM order_reviews
  GROUP BY order_id
)
```

然后 `orders LEFT JOIN reviews_by_order`，这样每个订单只有一个 `review_score`。

本专题有两个评价口径：

- 延迟 vs 评价对比：用订单级平均分，避免多评论订单重复计数；
- 核心 KPI 好评率：按 `order_reviews` 的评价记录数计算（README 已定义）。

## 4. 要回答的业务问题

1. 延迟订单和准时订单各占多少？
2. 延迟订单平均配送天数是否更长？
3. 延迟是否对应更低的平均评分、更高的低评分率（1–2 星）？
4. 全期好评率（4–5 星）是多少？
