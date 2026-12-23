# Day 5 方言速查（MySQL / PostgreSQL / SQLite）

面试里不可能永远只写 MySQL。下面这 5 组差异足够应付大多数 SQL 题。

| 场景 | MySQL | PostgreSQL | SQLite |
|---|---|---|---|
| 字符串拼接 | `CONCAT(a, b)`；默认 `\|\|` 是逻辑 OR | `a \|\| b` | `a \|\| b` |
| 空值回退 | `IFNULL(x, '默认')` 或 `COALESCE` | `COALESCE(x, '默认')` | `IFNULL` 或 `COALESCE` |
| 日期转年月 | `DATE_FORMAT(ts, '%Y-%m')` | `TO_CHAR(ts, 'YYYY-MM')` | `strftime('%Y-%m', ts)` |
| 限制行数 | `LIMIT 10` / `LIMIT 5, 10` | `LIMIT 10 OFFSET 5` | `LIMIT 10 OFFSET 5` |
| 布尔值 | `TRUE/FALSE` 通常按 1/0 处理 | 有真正的 boolean 类型 | 通常存 0/1 |

另外：

- 标识符引号：MySQL 常用反引号 `` `name` ``；PostgreSQL/SQLite 用双引号 `"name"`；字符串一律用单引号。
- 窗口函数：MySQL 8.0+、PostgreSQL 支持；SQLite 需要 3.25+。
- 可移植写法优先用 `COALESCE(...)`、标准 `JOIN ... ON ...`、`LIMIT n OFFSET m` 和显式子查询/CTE。
