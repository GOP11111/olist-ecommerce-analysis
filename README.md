# Olist 巴西电商经营与用户分析（SQL 项目）

基于 Olist 公开电商数据集，使用 MySQL 8.0 完成数据导入、经营指标分析、用户分层与可视化，目标是回答可落地的业务问题，而不是只展示 SQL 语法。

> 项目状态：7 天 SQL 冲刺计划完成；下一步是可视化/BI 与投递准备。

## 业务问题

1. **销售走势**：2017-01 至 2018-08，月度 GMV、订单量和客单价如何变化？是否存在明显增长、下滑或季节性？
2. **业务结构**：哪些商品品类和客户所在州贡献了主要 GMV 与订单？头部品类的集中度如何？
3. **支付行为**：支付方式和分期结构如何分布？不同支付方式的客单价是否存在差异？
4. **履约体验**：配送时长和延迟情况如何？延迟是否与低评分、差评相关？
5. **用户价值**：新老客结构、复购率、月度留存和 RFM 分层如何？哪些用户值得优先运营？

## 数据集

- 来源：[Kaggle - Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
- 许可：CC BY-NC-SA 4.0（以 Kaggle 原始页面为准）
- 业务背景：巴西电商平台上的订单、商品、卖家、客户、支付、评价与地理信息
- 数据跨度：2016-09 至 2018-10
- 规模：约 99,441 笔订单、96,096 位独立客户、112,650 条订单明细、3,095 位卖家
- 金额单位：巴西雷亚尔（BRL）

9 张表的字段说明和表关系见 [数据字典](docs/data_dictionary.md)。

| 表 | 字段含义 | 行数 |
|---|---|---:|
| `customers` | 客户、城市、州、邮编前缀 | 99,441 |
| `orders` | 订单状态与各阶段时间 | 99,441 |
| `order_items` | 订单明细：商品、卖家、价格、运费 | 112,650 |
| `order_payments` | 支付方式、分期、支付金额 | 103,886 |
| `order_reviews` | 评分与评论 | 99,224 |
| `products` | 商品品类、尺寸与重量 | 32,951 |
| `sellers` | 卖家城市与州 | 3,095 |
| `geolocation` | 邮编前缀对应的经纬度 | 1,000,163 |
| `product_category_name_translation` | 葡语品类名到英语品类名 | 71 |

## 统一分析口径

- **默认范围**：除数据校验外，KPI 与月度趋势均限定在分析期内已送达订单；评价按订单的下单时间归期，统计关联的评价记录。
- **分析期**：按下单时间 `order_purchase_timestamp`，取 2017-01-01 至 2018-08-31（左闭右开：`>= '2017-01-01'` 且 `< '2018-09-01'`）。
- **成交订单**：`orders.order_status = 'delivered'`。
- **GMV**：成交订单在分析期内的 `order_items.price` 之和；**不含运费** `freight_value`。
- **时间归属**：月度指标按 `order_purchase_timestamp` 所在月份归属。
- **评价指标**：按评价记录计算，不把评论条数当作订单数；具体见 KPI 口径。
- **原因**：2016 年样本量很少，2018-09 之后的数据不完整；趋势分析避开首尾不完整月份。

> 以上是 Day 1 先确定的统一口径。后续如调整，需要在 README、SQL 和图表中保持一致。

## 核心 KPI

| KPI | 口径 | 计算逻辑 | 分析期结果 |
|---|---|---|---|
| GMV（商品成交额） | 分析期内已送达订单的 `order_items.price` 之和，不含运费 | `SUM(price)`（限成交订单与时间范围） | R$13,181,027.13 |
| 成交订单量 | 分析期内的已送达订单数 | `COUNT(DISTINCT order_id)` | 96,211 |
| 客单价 AOV | 商品成交额 / 成交订单量 | `GMV / 成交订单量` | R$137.00 |
| 好评率 | 4–5 星评价记录数 / 全部评价记录数 | `SUM(review_score >= 4) / COUNT(*)` | 78.93% |

说明：

- GMV 采用“商品成交额”口径，便于单独观察运费与商品价值；用支付表口径分析时要注意多次支付会让金额重复。
- 客单价是订单级指标，不是“每个客户的平均消费”。
- 好评率是评价记录级指标；Day 4 的延迟评分对比使用订单级平均分，两者口径不同。

## 核心结论（5 条）

1. **增长明显，但高度依赖新客**：2018 年 1–8 月成交 52,783 单、GMV R$7.22M，已超过 2017 全年的 43,428 单、R$5.96M；2017-11 是峰值月（7,289 单、R$987,765.37）。到 2018-01，老客订单仅 135 单，占当月约 1.9%，增长仍主要来自新客。
2. **品类和区域都高度集中**：GMV Top 10 品类合计占全期约 62.5%，`health_beauty` 第一；SP 州 GMV 占约 38.4%，SP、RJ、MG 三州合计约 63.4%。
3. **复购和留存是主要短板**：客户复购率 3.00%，M1 次月留存加权约 0.48%；RFM 中 `high_value` 仅 1.79%，`at_risk_high_value` 7.72%，`new_or_potential` 33.79% 且平均只有 1 单。
4. **支付集中在信用卡**：信用卡支付金额占四种支付方式合计约 78.5%，boleto 约 18.0%，并存在一单多笔支付。
5. **配送延迟与低评价强相关**：96,203 个有实际送达时间的交付订单中，延迟订单 7,822 单、占 8.13%；延迟组平均评分 2.57、低评分率 53.98%，准时组分别为 4.30、9.17%。全期好评率 78.93%，平均评分 4.16。

## 详细分析

### 经营结构（Day 2）

以下数字均为分析期（2017-01-01 至 2018-08-31）内、状态为 `delivered` 的订单；GMV 取 `order_items.price` 之和，不含运费。支付金额使用 `order_payments.payment_value`，与商品 GMV 不是同一口径。

1. **规模增长，2017-11 是峰值月**  
   全期共 96,211 单、商品成交额 R$13.18M。2018 年 1–8 月成交 52,783 单、GMV R$7.22M，已超过 2017 全年的 43,428 单、R$5.96M；20 个月中的最高月是 2017-11，成交 7,289 单、GMV R$987,765.37。
2. **品类头部集中，销量与 GMV 排名不完全一致**  
   GMV Top 10 品类合计 R$8.23M，占全期商品成交额约 62.5%。`health_beauty` 以 R$1.23M 排名第一；`watches_gifts` 以更少的订单（5,491 单）取得第二（R$1.16M）；`bed_bath_table` 的订单数在 GMV Top 10 品类中最高（9,267 单），GMV 排名第三。
3. **区域高度集中**  
   SP 州 GMV 为 R$5.06M，占全期约 38.4%；SP、RJ、MG 三州合计约 63.4%，GMV Top 10 州合计约 87.9%。区域差异是后续运营分析的重点。
4. **支付高度集中于信用卡**  
   信用卡支付金额约 R$12.06M，占四种支付方式合计 R$15.38M 的约 78.5%；boleto 约 R$2.76M、占约 18.0%。部分订单存在一单多笔支付：例如 voucher 的 3,670 个订单对应 5,473 条支付记录。

### 用户分析（Day 3）

口径：客户按 `customer_unique_id` 识别；复购和 RFM 使用分析期（2017-01-01 至 2018-08-31）的 delivered 订单；M1 留存使用 2017-01 至 2018-07 的首单 cohort；RFM 快照日为 2018-09-01，分层规则为简化版自定义规则。

1. **复购率低，复购客户贡献订单有限**  
   分析期共有 93,104 个成交客户、96,211 单；其中 2,789 个客户下单 ≥2 次，客户复购率 3.00%，整体人均订单 1.03 单；复购客户贡献约 6.13% 的成交订单。
2. **次月留存低于 1%**  
   19 个首单 cohort 的 M1 留存率在 0.18%–0.72% 之间，按 cohort 人数加权约 0.48%（420 / 86,950）；留存和复购是后续增长的重点。
3. **RFM 高价值客户占比低，且存在高价值客户流失风险**  
   `high_value` 1,668 人（1.79%），平均 GMV R$294.45；`at_risk_high_value` 7,184 人（7.72%），平均 GMV R$281.96，平均距最近订单 318.6 天；两类合计约占客户 9.5%，是重点维护和唤醒对象。`new_or_potential` 31,457 人（33.79%），平均最近订单 81.7 天但平均仅 1.00 单，是二单转化池。
4. **增长主要由新客驱动，老客订单占比仍很低**  
   新客订单从 2017-01 的 749 单增长到 2018-01 的 6,934 单；2018-01 老客订单仅 135 单，占当月 7,069 单约 1.9%。老客客户数从 2017-01 的 1 人增至 2018-01 的 132 人，复购积累仍然缓慢。

### Day 3 图表

![RFM 客户分层](outputs/day03_rfm_segments.png)

![M1 次月留存](outputs/day03_m1_retention.png)

### 履约与评价（Day 4）

- 在 96,203 个有实际送达时间的交付订单中，延迟订单 7,822 单（8.13%），准时或提前 88,381 单；延迟组平均配送 31.46 天，准时组 10.80 天。
- 延迟组有评价订单 7,658 单，平均评分 2.57、低评分率 53.98%；准时组有评价订单 87,902 单，平均评分 4.30、低评分率 9.17%。
- 评价记录口径：96,095 条评价记录，好评率 78.93%，平均评分 4.16。
- 延迟与评价是相关关系，不能解释为因果；这里未控制品类、价格、地区和卖家等因素。

## 数据质量与处理

- `order_reviews` 原始 CSV 存在非标准转义，直接 `LOAD DATA` 会造成列错位；已用 Python 标准 CSV 解析器清洗为 TSV 后再导入。
- `sellers` 有一条 `seller_city` 包含反斜杠；该表导入时关闭 MySQL 转义以保留原值。
- 订单的部分时间为空，导入时转为 `NULL`；空字符串与 `NULL` 不混用。
- `order_items`、`order_payments`、`order_reviews` 都可能让一个订单对应多行。JOIN 后直接 `SUM` 会产生 fan-out 重复计算，后续分析需要先在订单粒度聚合或使用 `COUNT DISTINCT`。
- `geolocation` 同一个邮编前缀有多行；与客户/卖家表关联前必须先按邮编聚合，避免行数膨胀。

## 项目结构

```text
.
├── README.md
├── docs/
│   ├── data_dictionary.md
│   └── resume_bullets.md
├── scripts/
│   ├── day01_import_olist.sql
│   ├── day01_basic_queries.sql        # Day 1 基础 SQL 练习
│   ├── day02_joins_practice.sql       # Day 2 JOIN 手写题
│   ├── day03_window_practice.sql      # Day 3 窗口函数练习
│   ├── day05_high_freq_sql.sql        # Day 5 高频 SQL 练习
│   ├── plot_day03.py                  # Day 3 图表脚本
│   ├── prepare_olist_reviews_tsv.py   # 评论 CSV 清洗
│   └── ...
├── notes/
│   ├── day01_sql_basics.md
│   ├── day02_joins.md
│   ├── day03_window_functions.md
│   ├── day04_delivery_reviews.md
│   ├── day05_dialects.md
│   ├── day06_project_defense.md
│   ├── day07_action_plan.md
│   └── error_log.md
├── sql/
│   ├── day02_monthly_trend.sql
│   ├── day02_category_top10.sql
│   ├── day02_state_top10.sql
│   ├── day02_payment_types.sql
│   ├── day03_new_old_customers.sql
│   ├── day03_repeat_rate.sql
│   ├── day03_m1_retention.sql
│   ├── day03_rfm_segments.sql
│   ├── day04_delivery_vs_reviews.sql
│   └── day04_good_review_kpi.sql
├── outputs/
│   ├── day03_rfm_segments.csv
│   ├── day03_m1_retention.csv
│   ├── day03_rfm_segments.png
│   └── day03_m1_retention.png
└── data/                              # 原始数据，大文件不入 Git
```

## 当前进度

- [x] MySQL 8.0 环境可用，完成 Olist 9 张表导入与行数核对
- [x] Day 1 基础 SQL 8 题最终校对
- [x] Day 1 数据字典与 KPI 口径确认
- [x] README 框架
- [x] GitHub 首次提交
- [x] Day 2：月度 GMV/订单、品类、地区、支付四条项目 SQL
- [x] Day 2：初步业务结论（4 条）
- [x] Day 2：JOIN 手写题
- [x] Day 2：错题记录与 README/代码提交
- [x] Day 3：CTE/窗口函数学习与 8 道练习
- [x] Day 3：新老客、复购、M1 留存、RFM 项目查询
- [x] Day 3：2 张图
- [x] Day 3：README 与代码提交
- [x] Day 4：交付延迟/评价专题
- [x] Day 4：好评率 KPI
- [x] Day 4：5 条核心结论与局限
- [x] Day 4：README 与最终提交
- [ ] Day 4：索引/EXPLAIN 与项目答辩题（可选）
- [x] Day 5：方言速查与高频 SQL 5 题
- [x] Day 5：简历项目 bullet 初稿
- [x] Day 6：项目追问与复购率 SQL 模拟
- [x] Day 6：项目答辩稿
- [x] Day 6：LEFT JOIN 反连接再确认
- [x] Day 7：简历项目 bullet 定稿与 GitHub 清理
- [x] Day 7：高频 SQL 口述自测
- [x] Day 7：复盘与投递/补弱清单

## 局限与后续

- 数据集不包含流量、曝光、退款原因和营销成本，无法计算转化率、ROI 等指标。
- `product_category_name_translation` 的映射不完整时，需要用 `LEFT JOIN` 并检查未翻译品类。
- 这是历史公开数据集，结论只代表该数据集，不代表当前业务。
- 延迟与评分的关系是相关关系，未做品类、价格、地区、卖家等混杂因素控制，不能当作因果。
- 部分交付订单没有实际送达时间或评价；延迟/评价对比基于有评价订单，且使用订单级平均评分，与好评率的评价记录口径不同。
- M1 只衡量客户首单后的下一个自然月留存，尚未扩展到 M2–M6；RFM 使用相对分位（NTILE）和简化分层规则，阈值不是绝对标准。

## 复现

1. 从 Kaggle 原始页面下载数据，放入 `data/olist_brazilian_ecommerce/raw/`。
2. 运行 `scripts/prepare_olist_reviews_tsv.py` 生成清洗后的评论 TSV。
3. 把需要导入的文件放到 MySQL 的 `secure_file_priv` 目录，按本地路径调整 `scripts/day01_import_olist.sql` 后执行。
4. 在 MySQL 中执行 `USE olist;`，再运行后续分析 SQL。

数据文件较大，不会提交到 Git；请按数据源说明自行下载。
