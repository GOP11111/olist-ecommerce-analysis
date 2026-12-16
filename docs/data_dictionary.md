# Olist 数据字典

本项目的 9 张表由 [day01_import_olist.sql](../scripts/day01_import_olist.sql) 导入 MySQL。金额单位为巴西雷亚尔（BRL），时间字段为数据集原始时间，未做时区转换。

## 1. 表清单

| 表 | 粒度 | 主键 | 行数 |
|---|---|---|---:|
| `customers` | 一行一个 `customer_id` | `customer_id` | 99,441 |
| `orders` | 一行一个订单 | `order_id` | 99,441 |
| `order_items` | 一行一个订单内的商品明细 | `order_id, order_item_id` | 112,650 |
| `order_payments` | 一行一个订单的支付记录 | `order_id, payment_sequential` | 103,886 |
| `order_reviews` | 一行一条评价记录 | `review_row_id`（导入时新增） | 99,224 |
| `products` | 一行一个商品 | `product_id` | 32,951 |
| `sellers` | 一行一个卖家 | `seller_id` | 3,095 |
| `geolocation` | 一行一条邮编对应的位置记录，无主键 | — | 1,000,163 |
| `product_category_name_translation` | 一行一个葡语品类名到英语的映射 | `product_category_name` | 71 |

## 2. 实体关系（ER）

```mermaid
erDiagram
    customers ||--|| orders : "customer_id"
    orders ||--|{ order_items : "order_id"
    orders ||--o{ order_payments : "order_id"
    orders ||--o{ order_reviews : "order_id"
    products ||--o{ order_items : "product_id"
    sellers ||--o{ order_items : "seller_id"
    product_category_name_translation ||--o{ products : "product_category_name"
    customers }o--o{ geolocation : "zip_prefix (not FK)"
    sellers }o--o{ geolocation : "zip_prefix (not FK)"
```

说明：

- 在本数据集中，`customers` 和 `orders` 通过 `customer_id` 一一对应；`customer_unique_id` 才表示跨订单的真实客户。分析复购时必须以 `customer_unique_id` 聚合。
- `order_items`、`order_payments`、`order_reviews` 与订单是一对多关系。与订单表 JOIN 后直接统计金额、件数或评价数，可能产生 fan-out 重复计数。
- `geolocation` 与客户/卖家只是通过邮编前缀“近似关联”，没有外键，而且一个邮编前缀有多条经纬度记录。关联前要先按 `geolocation_zip_code_prefix` 聚合。
- 上述关系图只展示核心关联；明细表之间的多对多关系是多条一对多关系组合出来的。

## 3. 表字段

### customers（客户表）

| 字段 | 类型 | 允许空 | 说明 |
|---|---|---|---|
| `customer_id` | VARCHAR(32) | NO | 订单级客户键，主键；一个订单对应一个 `customer_id` |
| `customer_unique_id` | VARCHAR(32) | NO | 真实客户键，可跨多个订单重复出现 |
| `customer_zip_code_prefix` | VARCHAR(10) | NO | 邮编前缀，保留前导零 |
| `customer_city` | VARCHAR(100) | NO | 客户城市 |
| `customer_state` | CHAR(2) | NO | 客户州代码（两位缩写） |

### orders（订单表）

| 字段 | 类型 | 允许空 | 说明 |
|---|---|---|---|
| `order_id` | VARCHAR(32) | NO | 订单主键 |
| `customer_id` | VARCHAR(32) | NO | 关联 `customers.customer_id` |
| `order_status` | VARCHAR(20) | NO | 订单状态：`delivered`、`shipped`、`canceled` 等 |
| `order_purchase_timestamp` | DATETIME | NO | 下单时间，月度趋势的归期字段 |
| `order_approved_at` | DATETIME | YES | 付款审核时间 |
| `order_delivered_carrier_date` | DATETIME | YES | 交给承运商的时间 |
| `order_delivered_customer_date` | DATETIME | YES | 实际送达客户的时间 |
| `order_estimated_delivery_date` | DATETIME | NO | 预计送达时间 |

### order_items（订单明细表）

| 字段 | 类型 | 允许空 | 说明 |
|---|---|---|---|
| `order_id` | VARCHAR(32) | NO | 关联 `orders.order_id` |
| `order_item_id` | INT | NO | 订单内明细序号，与订单号组成主键 |
| `product_id` | VARCHAR(32) | NO | 关联 `products.product_id` |
| `seller_id` | VARCHAR(32) | NO | 关联 `sellers.seller_id` |
| `shipping_limit_date` | DATETIME | NO | 卖家发货截止时间 |
| `price` | DECIMAL(10,2) | NO | 商品价格 |
| `freight_value` | DECIMAL(10,2) | NO | 运费 |

### order_payments（支付表）

| 字段 | 类型 | 允许空 | 说明 |
|---|---|---|---|
| `order_id` | VARCHAR(32) | NO | 关联 `orders.order_id` |
| `payment_sequential` | INT | NO | 同一订单的支付序号，与订单号组成主键 |
| `payment_type` | VARCHAR(20) | NO | 支付方式：信用卡、boleto、voucher 等 |
| `payment_installments` | INT | NO | 分期数 |
| `payment_value` | DECIMAL(10,2) | NO | 该笔支付金额 |

### order_reviews（评价表）

| 字段 | 类型 | 允许空 | 说明 |
|---|---|---|---|
| `review_row_id` | BIGINT UNSIGNED | NO | 导入时为去重与定位新增的自增代理主键；原始 CSV 没有此列 |
| `review_id` | VARCHAR(32) | NO | 原始评价 ID |
| `order_id` | VARCHAR(32) | NO | 关联 `orders.order_id` |
| `review_score` | TINYINT UNSIGNED | NO | 评分，1–5 分 |
| `review_comment_title` | VARCHAR(100) | YES | 评论标题，空值已转为 `NULL` |
| `review_comment_message` | TEXT | YES | 评论正文，空值已转为 `NULL` |
| `review_creation_date` | DATETIME | NO | 评价发起时间 |
| `review_answer_timestamp` | DATETIME | NO | 评价回复时间 |

### products（商品表）

| 字段 | 类型 | 允许空 | 说明 |
|---|---|---|---|
| `product_id` | VARCHAR(32) | NO | 商品主键 |
| `product_category_name` | VARCHAR(100) | YES | 葡语品类名；部分为空 |
| `product_name_lenght` | INT | YES | 商品名称长度（原字段拼写为 `lenght`） |
| `product_description_lenght` | INT | YES | 商品描述长度（原字段拼写为 `lenght`） |
| `product_photos_qty` | INT | YES | 商品图片数量 |
| `product_weight_g` | INT | YES | 商品重量（克） |
| `product_length_cm` | INT | YES | 商品长度（厘米） |
| `product_height_cm` | INT | YES | 商品高度（厘米） |
| `product_width_cm` | INT | YES | 商品宽度（厘米） |

### sellers（卖家表）

| 字段 | 类型 | 允许空 | 说明 |
|---|---|---|---|
| `seller_id` | VARCHAR(32) | NO | 卖家主键 |
| `seller_zip_code_prefix` | VARCHAR(10) | NO | 卖家邮编前缀，保留前导零 |
| `seller_city` | VARCHAR(100) | NO | 卖家城市 |
| `seller_state` | CHAR(2) | NO | 卖家州代码 |

### geolocation（地理位置表）

| 字段 | 类型 | 允许空 | 说明 |
|---|---|---|---|
| `geolocation_zip_code_prefix` | VARCHAR(10) | NO | 邮编前缀 |
| `geolocation_lat` | DOUBLE | NO | 纬度 |
| `geolocation_lng` | DOUBLE | NO | 经度 |
| `geolocation_city` | VARCHAR(100) | NO | 城市 |
| `geolocation_state` | CHAR(2) | NO | 州代码 |

### product_category_name_translation（品类翻译表）

| 字段 | 类型 | 允许空 | 说明 |
|---|---|---|---|
| `product_category_name` | VARCHAR(100) | NO | 葡语品类名；关联 `products.product_category_name` |
| `product_category_name_english` | VARCHAR(100) | NO | 英文品类名 |

## 4. 关联键速查

```text
customers.customer_id          = orders.customer_id
orders.order_id                = order_items.order_id
orders.order_id                = order_payments.order_id
orders.order_id                = order_reviews.order_id
order_items.product_id         = products.product_id
order_items.seller_id          = sellers.seller_id
products.product_category_name = product_category_name_translation.product_category_name
customers.customer_zip_code_prefix ≈ geolocation.geolocation_zip_code_prefix
sellers.seller_zip_code_prefix     ≈ geolocation.geolocation_zip_code_prefix
```

`≈` 表示邮编前缀不是严格外键，关联前必须先处理 `geolocation` 的重复邮编。

## 5. 数据质量与使用注意

- 评价 CSV 有非标准转义，直接导入会错列；本项目使用清洗后的 TSV，具体见 [data README](../data/olist_brazilian_ecommerce/README.md)。
- `sellers` 有一个城市名包含反斜杠，导入时需关闭 MySQL 默认转义以保留原值。
- `orders` 的签收时间可能为空；`NULL` 表示没有记录，不等于 0 或空字符串。
- `order_items` 与 `order_payments` 的金额不能简单在同一个 JOIN 中相加；先确认统计粒度。
- 评价、支付、商品明细与订单的数量级不同，做趋势或 KPI 时要先决定“订单级”还是“明细级”。
- `product_category_name_translation` 可能未覆盖全部品类；分析品类英文名时使用 `LEFT JOIN`，并保留葡语名做回退。
