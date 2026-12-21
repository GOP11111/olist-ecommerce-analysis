# Day 3 CTE 与窗口函数入门

目标：能读懂并写出 CTE、窗口函数，并完成“每月新客/老客订单”项目查询。

## 1. CTE：给中间结果起个名字

CTE（Common Table Expression）可以把一步查询暂时命名，供后面的查询使用：

```sql
WITH orders_2018 AS (
  SELECT order_id, customer_id, order_purchase_timestamp
  FROM orders
  WHERE order_purchase_timestamp >= '2018-01-01'
    AND order_purchase_timestamp < '2019-01-01'
)
SELECT COUNT(*) AS orders_2018_count
FROM orders_2018;
```

- CTE 只在当前这条语句中有效。
- 多个 CTE 可以用逗号分隔，后一个可以引用前一个。
- 作用：把一个复杂查询拆成“先算明细、再算汇总”的步骤，避免很深的嵌套子查询。

## 2. 窗口函数：保留明细行，同时计算组内结果

`GROUP BY` 会把多行压成一行；窗口函数**不会减少行数**，而是给每一行附带一个“组内计算值”。

语法：

```sql
函数名(...) OVER (
  PARTITION BY 分组列
  ORDER BY 排序键
)
```

- `PARTITION BY`：按什么分组计算；省略时整个结果是一组。
- `ORDER BY`：组内按什么顺序计算；不同窗口函数对它的要求不同。
- 外层最后的 `ORDER BY` 才是控制最终输出顺序。

### 2.1 找每个客户的首单时间

```sql
SELECT
  customer_id,
  order_id,
  order_purchase_timestamp,
  MIN(order_purchase_timestamp) OVER (
    PARTITION BY customer_id
  ) AS first_purchase_ts
FROM orders
LIMIT 10;
```

每条订单行仍然保留，只是多了一列：该客户所有订单中最早的下单时间。

> 这里的例子用 `orders.customer_id` 演示窗口语法；做真实客户分析时要注意 Olist 的“真实客户”标识是 `customers.customer_unique_id`。

### 2.2 行号与排名

```sql
SELECT
  customer_id,
  order_id,
  order_purchase_timestamp,
  ROW_NUMBER() OVER (
    PARTITION BY customer_id
    ORDER BY order_purchase_timestamp
  ) AS rn
FROM orders
LIMIT 10;
```

假设同一个客户有三单，按时间排序后：

- `ROW_NUMBER()`：1、2、3；
- `RANK()`：如果第一、第二同一时间，会是 1、1、3；
- `DENSE_RANK()`：如果第一、第二同一时间，会是 1、1、2。

### 2.3 累计与前后行

```sql
-- 假设当前查询结果里已经有 amount 列（例如连接 order_items 后得到）
SUM(amount) OVER (
  PARTITION BY customer_id
  ORDER BY order_purchase_timestamp
) AS cumulative_amount
```

不加 `ORDER BY` 时，是每个分区的总额；加 `ORDER BY` 时，通常是按顺序累计。

`LAG` / `LEAD` 可以取同一分区内上一行 / 下一行的值，常用于计算“上一次下单时间”：

```sql
LAG(order_purchase_timestamp, 1) OVER (
  PARTITION BY customer_id
  ORDER BY order_purchase_timestamp
) AS previous_order_ts
```

## 3. 窗口函数不能直接写在 WHERE 里

窗口函数在 `WHERE`、`GROUP BY`、`HAVING` 之后，最终 `ORDER BY` 之前计算；因此不能在 `WHERE` 中引用窗口函数算出的结果。要筛选排名或首单，需要先在一个 CTE 里算出窗口值，再在外层过滤：

```sql
WITH ranked_orders AS (
  SELECT
    customer_id,
    order_id,
    ROW_NUMBER() OVER (
      PARTITION BY customer_id
      ORDER BY order_purchase_timestamp
    ) AS rn
  FROM orders
)
SELECT *
FROM ranked_orders
WHERE rn = 1;
```

## 4. 条件分类：CASE

```sql
CASE
  WHEN 条件 THEN '结果1'
  ELSE '结果2'
END AS 新列名
```

例如按金额分档、按日期判断是否首单，都适合用 `CASE`。

## 5. 新老客题目的关键

- 客户身份要用 `customer_unique_id`，不是 `customer_id`。
- “首单”是整个历史中最早的已交付订单，不能用 2017-01 之后的订单再算首单；否则 2017 年之前已经买过的老客会被误判为新客。
- 可以先用 CTE 保留全部 `delivered` 订单，再用窗口函数算每个客户的首单时间；最后在外层限定 2017-01 至 2018-08。
- 窗口函数不能直接放 `WHERE`；需要在外层筛选的时候，先 CTE。

## 6. NTILE 与 RFM 分层

`NTILE(n) OVER (ORDER BY ...)` 会按排序把行切成 n 个大小尽量相等的桶，桶号从 1 开始。

本项目用 5 分制，5 分最好：

- Recency（最近一次购买）：`recency_days` 越小越好，所以用 `NTILE(5) OVER (ORDER BY recency_days DESC)`，让最近购买的人得到 5 分；
- Frequency（购买次数）：越多越好，所以用 `NTILE(5) OVER (ORDER BY frequency ASC)`；
- Monetary（消费金额）：越高越好，所以用 `NTILE(5) OVER (ORDER BY monetary ASC)`。

注意：`NTILE` 只是相对分组，不是固定金额/次数阈值；并列值可能被切到不同桶。分层规则属于业务定义，写进 README 时要说明清楚。
