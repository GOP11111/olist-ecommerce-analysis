# SQL 错题与卡点记录

记录真实出错或卡住的地方，复习时优先看这里。

| # | 日期 | 场景 | 错因 / 卡点 | 正确做法 / 记住 |
|---:|---|---|---|---|
| 1 | Day 1 | 直接在编辑器写 `WHERE` | `WHERE` 是子句，不能单独成句；Workbench 出现红色波浪线 | 完整语句是 `SELECT ... FROM ... WHERE ...` |
| 2 | Day 1 | Q1、Q3、Q4、Q8 排序 | 把“从高到低 / 从多到少”和 `ASC` 混了；并列排序方向也写反 | `ASC` 升序，`DESC` 降序；多个排序键分别指定方向，如 `price DESC, order_id ASC` |
| 3 | Day 1 | Q4 起列名和别名 | 真实列是 `customer_state`，却直接写 `state`；缺 `FROM`；聚合列没有起别名 | 输出别名写 `customer_state AS state`；聚合列也要 `AS customer_count`；先确定表再分组 |
| 4 | Day 2 | 州 GMV 项目查询 | 把上一题的 `month` 带进 SELECT/GROUP BY，结果变成“州 + 月” | `GROUP BY` 决定最终一行的粒度；一行一个州就只按州分组 |
| 5 | Day 2 | 月度、品类、地区、支付、Q3 | 习惯用 `COUNT(*)` / `COUNT(seller_id)` 数订单，JOIN 明细后数成了行数 | 订单数用 `COUNT(DISTINCT o.order_id)`；商品件数才用 `COUNT(*)`；GMV 用 `SUM(oi.price)` |
| 6 | Day 2 | Q1、Q6 | 在 `customers` 上过滤 `order_status`；在商品翻译查询里硬加订单过滤 | 字段在哪张表就 JOIN 哪张表；商品-翻译数据质量题不是订单分析，不需要 `orders` 过滤 |
| 7 | Day 2 | Q5 日期范围 | 写 `< '2018-08-01'` 以为包含 8 月；起始时间也误用了 2017 年 | 时间范围用左闭右开；“到 8 月底”写 `< '2018-09-01'`；题目指定的时间范围优先于表头默认值 |
| 8 | Day 2 | Q7 自连接 | `<>` 会产生 `(A,B)` 和 `(B,A)` 两个方向；`GROUP BY` 不能消除反向重复；`GROUP BY` 中的 `order_id` 最好限定别名 | 用 `a.product_id < b.product_id` 保证只出现一次；`GROUP BY a.order_id, product_1, product_2`；需要稳定顺序就加 `ORDER BY` |
| 9 | Day 2 | Q8 LEFT JOIN | 在 `WHERE` 里写 `r.review_id IS NOT NULL`，把未匹配的左表行过滤掉了；统计“有评价的订单”却用了 `r.review_id` | `LEFT JOIN` 后在 `WHERE` 过滤右表会变成近乎 INNER JOIN；统计订单数要看目标粒度，`reviewed_orders` 用 `COUNT(DISTINCT r.order_id)` |
| 10 | Day 5 | 高频 Q2 | 排名题漏了题头统一分析期，CTE 里只写了 `delivered` | 先读题头默认范围；需要统一时间时在聚合 CTE 内就加时间过滤 |
| 11 | Day 6 | 错题重做 | 找“没有评价的订单”又写了 `r.review_id IS NOT NULL` | `LEFT JOIN` 后右表 `IS NULL` 才表示没匹配；`IS NOT NULL` 只保留有匹配，效果接近 INNER JOIN；也可用 `NOT EXISTS` |
