# Day 2 JOIN 速查（30 分钟版）

目标：理解 JOIN 如何连接多张表，能识别 fan-out，并写出第一个按月汇总的项目查询。

## 1. 为什么需要 JOIN

- `orders` 有订单时间和状态，但没有客户的州；
- `customers` 有客户州，但没有订单金额；
- `order_items` 有商品价格，但没有订单状态。

要回答“某个州的已送达订单共卖了多少钱”，必须把这些表连接起来。

JOIN 的核心：**用两边的键把同一业务对象的行匹配起来**。

```sql
customers.customer_id = orders.customer_id
orders.order_id       = order_items.order_id
order_items.product_id = products.product_id
```

## 2. 基本写法

```sql
SELECT o.order_id, o.order_status, c.customer_state
FROM orders AS o
JOIN customers AS c
  ON c.customer_id = o.customer_id
LIMIT 5;
```

- `o`、`c` 是表别名，用来简化字段名，避免多表有同名字段时产生歧义。
- `JOIN` 默认是 `INNER JOIN`：只保留两边都能匹配上的行。
- `LEFT JOIN`：保留左表的所有行；右表没有匹配时，右表字段为 `NULL`。
- 连接条件写在 `ON` 里；行过滤写在 `WHERE` 里。
- 不要忘记 `ON`，否则会变成笛卡尔积，行数会爆炸。
- 多表字段同名时一定要加表别名，例如 `o.order_id`、`oi.order_id`。

## 3. 一对多与 fan-out

`orders` 与 `order_items` 是一对多：一个订单可以有多条商品明细。

例如：

```text
订单 A 有 2 件商品
订单 B 有 1 件商品
```

JOIN 后会得到 3 行。此时：

- `COUNT(*)` = 3，数的是“行”，也就是商品明细行；
- `COUNT(DISTINCT o.order_id)` = 2，数的是订单。

这就是 **fan-out**：连接后行数变多，聚合的口径可能被放大。

规则：

- 统计订单数、客户数、支付笔数时，先想清楚结果的一行代表什么；
- 一个订单连多条明细时，订单数用 `COUNT(DISTINCT order_id)`；
- GMV 是明细金额求和，用 `SUM(oi.price)`，这恰好是明细粒度；
- 如果同时连接 `order_items` 和 `order_payments`，一个订单可能变成“商品数 × 支付数”行，金额会被重复加。复杂分析要先在各自粒度聚合，再 JOIN。

快速检查 fan-out（先跑一下，观察两个数是否不同）：

```sql
SELECT
  COUNT(*) AS joined_rows,
  COUNT(DISTINCT o.order_id) AS distinct_orders
FROM orders AS o
JOIN order_items AS oi
  ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp < '2018-09-01';
```

## 4. 按月汇总

MySQL 用 `DATE_FORMAT` 把时间截成月份：

```sql
DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS month
```

`%Y` 是四位年，`%m` 是两位月，结果类似 `2017-01`。

可以先缩小到订单表验证语法：

```sql
SELECT
  DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS month,
  COUNT(*) AS order_count
FROM orders
GROUP BY month
ORDER BY month;
```

月度项目查询要同时做四件事：

1. JOIN `orders` 和 `order_items`；
2. WHERE 限定 `delivered` 和统一分析期；
3. SELECT 月份、订单数、GMV；
4. GROUP BY 月份并按月份排序。

别忘了：订单数用 `COUNT(DISTINCT o.order_id)`，GMV 用 `SUM(oi.price)`。

## 5. LEFT JOIN 与 COALESCE（处理缺失映射）

商品品类可能为空，部分葡语品类名也可能没有英语翻译。为了不丢数据，应该把翻译表 `LEFT JOIN` 过来，再用 `COALESCE` 做回退：

```sql
SELECT
  COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category
FROM products AS p
LEFT JOIN product_category_name_translation AS t
  ON t.product_category_name = p.product_category_name
LIMIT 5;
```

- `LEFT JOIN`：即使右表没有匹配，也保留左表的商品行。
- `COALESCE(a, b, c)`：返回第一个非 NULL 的值，常用于“英文名缺失就回退到葡语名，再不行用 unknown”。
- 如果用了 `LEFT JOIN` 后又把翻译表的字段放在 `WHERE` 里过滤，可能把未匹配的行过滤掉，效果相当于内连接；需要保留未匹配时，条件要放在 `ON` 里或用 `IS NULL` 判断。

## 6. 常见报错

- `Unknown column 'customer_state' in 'field list'`：没有 JOIN `customers`，或者表别名写错。
- `Column 'order_id' in field list is ambiguous`：多张表都有同名字段，要加别名。
- 行数比预期多很多：检查是否漏了 `ON`，或者发生了一对多 fan-out。
- 查询结果月份顺序错乱：加 `ORDER BY month`。

## 7. 自连接（self join）

自连接是把**同一张表连接两次**，必须给两个不同的别名，否则数据库无法区分左右两份数据。

典型结构：

```sql
SELECT a.some_column, b.some_column
FROM some_table AS a
JOIN some_table AS b
  ON a.common_key = b.common_key
 AND a.some_column <> b.some_column;
```

例如，假设有一张员工表，既有员工也有经理：

```sql
SELECT e.name AS employee, m.name AS manager
FROM employees AS e
LEFT JOIN employees AS m
  ON e.manager_id = m.employee_id;
```

自连接常用于“同一对象内部两两配对/比较”，比如同一个订单里的两个商品。为了避免同一对被重复列出两次，可以用 `a.product_id < b.product_id` 而不是 `<>`。
