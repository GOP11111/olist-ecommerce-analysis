# Day 1 SQL 基础笔记（MySQL 8.0）

这份笔记对应 Olist 项目 Day 1 的 60 分钟学习环节。目标不是背语法，而是能解释并独立写出：

```sql
SELECT ... FROM ... WHERE ... GROUP BY ... HAVING ... ORDER BY ... LIMIT ...
```

SQL 是声明式语言：你描述“想要什么结果”，数据库负责决定怎么执行；不需要写 for 循环。

## 0. Workbench 操作

- 每次开始先执行一次 `USE olist;`，确认操作的是 Olist 库。
- 写练习时：鼠标放在某条 SELECT 语句内部，按 `Ctrl+Enter` 执行当前语句。
- 不要用 `Ctrl+Shift+Enter` 跑包含空答案的整个练习文件。
- SQL 字符串用英文单引号，例如 `'delivered'`；语句用英文分号结尾。
- 注释用 `-- 内容`，`--` 后面要有空格。
- 结果看 Result Grid；报错看 Output / Action Output。

## 1. 查询骨架

```sql
SELECT order_id, order_status
FROM orders
WHERE order_status = 'delivered'
ORDER BY order_purchase_timestamp DESC
LIMIT 5;
```

- `SELECT`：要哪些列；`*` 表示所有列（探索时用，正式查询写清楚列名）。
- `FROM`：从哪张表查。
- `WHERE`：筛选行。
- `ORDER BY`：排序；`ASC` 升序（默认），`DESC` 降序。
- `LIMIT 5`：只取前 5 行。
- 别名：`SELECT order_id AS id FROM orders;`。`AS` 可以省略，但写出来更清楚。

书写顺序：

```text
SELECT → FROM → WHERE → GROUP BY → HAVING → ORDER BY → LIMIT
```

大致执行顺序：

```text
FROM → WHERE → GROUP BY → HAVING → SELECT → DISTINCT → ORDER BY → LIMIT
```

所以：`WHERE` 在分组前过滤“行”，`HAVING` 在分组后过滤“组”；`WHERE` 不能直接使用聚合函数。

## 2. WHERE：过滤行

常用条件：

```sql
WHERE order_status = 'delivered'
WHERE order_status IN ('delivered', 'shipped')
WHERE order_purchase_timestamp >= '2018-01-01'
  AND order_purchase_timestamp < '2019-01-01'
WHERE order_delivered_customer_date IS NULL
```

- 文本值用单引号，数字不用引号。
- `AND`、`OR` 混用时加括号，例如：
  ```sql
  WHERE (order_status = 'delivered' OR order_status = 'shipped')
    AND order_purchase_timestamp >= '2018-01-01'
  ```
- 日期范围推荐“左闭右开”：`>= '2018-01-01' AND < '2019-01-01'`，这样不会漏掉 2018-12-31 当天带时分秒的数据，也不用写 `BETWEEN '2018-01-01' AND '2018-12-31'` 这种容易漏数据的边界。
- `LIKE '%paulo%'` 可以做文本模糊匹配。
- 空值只能用 `IS NULL` / `IS NOT NULL`，不能用 `= NULL`。

## 3. ORDER BY 与 LIMIT

```sql
SELECT order_id, price
FROM order_items
ORDER BY price DESC, order_id ASC
LIMIT 10;
```

- 多个排序键：先按第一个排，遇到相同值再按第二个排。
- `LIMIT` 放在 `ORDER BY` 后面。
- 不排序就 `LIMIT`，结果是“任意几行”，没有“前 N 名”的业务含义。
- MySQL 中 `NULL` 在升序时通常排在最前，降序时排在最后。
- 业务里的“Top N”通常就是 `ORDER BY ... LIMIT N`。

## 4. DISTINCT：结果去重

```sql
SELECT DISTINCT order_status
FROM orders
ORDER BY order_status;
```

- 去掉 SELECT 结果中的重复行。
- 如果 SELECT 多个列，去重对象是“多列组合”，不是只对第一列去重。
- `COUNT(DISTINCT customer_unique_id)` 表示统计不同且非空的 `customer_unique_id` 数量。

## 5. NULL：缺失值

- `NULL` 表示“未知/缺失”，不是 0，也不是空字符串。
- 判断空值：
  ```sql
  WHERE order_delivered_customer_date IS NULL
  ```
- `NULL = NULL` 的结果不是真，而是“未知”；所以 `= NULL`、`<> NULL` 都不能用来判断空值。
- 聚合函数通常会忽略 NULL：`COUNT(column)`、`SUM`、`AVG`、`MIN`、`MAX`。
- `AVG(column)` 的分母是“该列非空的行数”，不是总行数。
- 注意：`WHERE column <> 'x'` 会排除 `column` 为 NULL 的行，因为 NULL 与任何值比较都得到“未知”。

### COUNT(*) 和 COUNT(column)

| 写法 | 含义 |
|---|---|
| `COUNT(*)` | 数“行”，所有行都算 |
| `COUNT(column)` | 数该列“非空”的行 |
| `COUNT(DISTINCT column)` | 数该列“不同且非空”的值 |
| `COUNT(*) - COUNT(column)` | 该列 NULL 的行数 |

可以在同一个 SELECT 里放多个计数：

```sql
SELECT
  COUNT(*) AS total_rows,
  COUNT(order_delivered_customer_date) AS not_null_rows,
  COUNT(*) - COUNT(order_delivered_customer_date) AS null_rows
FROM orders;
```

## 6. GROUP BY 与聚合

```sql
SELECT seller_state, COUNT(*) AS seller_count
FROM sellers
GROUP BY seller_state
ORDER BY seller_count DESC;
```

- `GROUP BY` 把相同键的行压成一行；每个组输出一行。
- 常用聚合：`COUNT`、`SUM`、`AVG`、`MIN`、`MAX`。
- 在 MySQL 的 `ONLY_FULL_GROUP_BY` 模式下，SELECT 里的非聚合列必须出现在 GROUP BY 中。
- 例如按 `seller_state` 分组时，SELECT 里放 `seller_city` 通常会报错：一个州可能对应多个城市，数据库不知道该显示哪个城市。

## 7. HAVING：过滤组

```sql
SELECT seller_state, COUNT(*) AS seller_count
FROM sellers
GROUP BY seller_state
HAVING COUNT(*) > 100
ORDER BY seller_count DESC;
```

## 8. WHERE 与 HAVING 的区别（必须能口述）

| | WHERE | HAVING |
|---|---|---|
| 作用时机 | 分组之前 | 分组之后 |
| 过滤对象 | 原始行 | 分组结果 |
| 能否直接用聚合函数 | 不能 | 能 |
| 典型例子 | 限定 2017 年下单的订单 | 只保留订单数 > 1000 的订单状态 |

两者可以在同一个查询里出现，执行时先 WHERE，再 GROUP BY，再 HAVING。

如果只是过滤原始行，优先放 WHERE；过滤“组”才用 HAVING。

## 9. 常见报错排查

- `No database selected`：先执行 `USE olist;`。
- `Unknown column 'xxx'`：检查列名拼写。注意原始字段名是 `product_name_lenght`、`product_description_lenght`（原数据就是 `lenght`）。
- 语法错误：检查 SELECT 列表末尾多写的逗号、字符串是否用了英文单引号、括号是否配对、语句末尾是否有分号。
- `ONLY_FULL_GROUP_BY` 相关报错：SELECT 中出现了未分组的非聚合列；把它加入 GROUP BY，或用聚合函数包起来。
- 查询结果为空：先检查状态大小写、日期范围；可用 `SELECT DISTINCT order_status FROM orders;` 看看实际值。
- 结果和预期行数不一致：先检查是否有 `WHERE` 条件、是否忘了 `GROUP BY`、是否把“行数”当成了“计数列”。

## 10. 做完前自测

能用自己的话回答这 5 个问题，再去做题：

1. `WHERE` 和 `HAVING` 分别在什么阶段生效？
2. 为什么 `WHERE COUNT(*) > 100` 不对？
3. `COUNT(*)` 和 `COUNT(column)` 的区别是什么？
4. 为什么不能写 `WHERE column = NULL`？
5. 为什么要先 `ORDER BY` 再 `LIMIT`，才能得到“前 10”？
