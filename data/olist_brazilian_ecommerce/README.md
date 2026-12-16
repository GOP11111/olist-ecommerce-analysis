# Olist Brazilian E-Commerce 数据集

- 下载日期：2026-12-15
- 原始来源：[Kaggle - Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
- 本次下载镜像：[GitHub 镜像仓库](https://github.com/Zowye/Kaggle_Brazilian_ecommerce_Public_Dataset_by_Olist)
- 许可：CC BY-NC-SA 4.0（以 Kaggle 原始页面为准）
- 压缩包：`olist_brazilian_ecommerce.zip`
- 解压目录：`raw/`

说明：外层目录和压缩包统一使用英文蛇形命名；CSV 保留 Kaggle 原始文件名，方便对照数据字典、复现导入脚本，也避免 MySQL 路径出现空格或中文带来的问题。

## 文件清单

| 文件名 | 中文名 | 内容 |
|---|---|---|
| `olist_customers_dataset.csv` | 客户表 | 客户及其城市、州、邮编前缀；`customer_unique_id` 才是真实客户标识 |
| `olist_orders_dataset.csv` | 订单表 | 订单状态、下单、付款、发货、送达、预计送达时间 |
| `olist_order_items_dataset.csv` | 订单明细表 | 每个订单内的商品、卖家、价格、运费、发货时限 |
| `olist_order_payments_dataset.csv` | 支付表 | 支付方式、分期数、支付金额 |
| `olist_order_reviews_dataset.csv` | 评价表 | 评分、评论标题、评论内容、评价时间 |
| `olist_products_dataset.csv` | 商品表 | 商品品类、名称/描述长度、照片数量、重量和尺寸 |
| `olist_sellers_dataset.csv` | 卖家表 | 卖家城市、州、邮编前缀 |
| `olist_geolocation_dataset.csv` | 地理位置表 | 巴西邮编前缀对应的经纬度（数据量最大） |
| `product_category_name_translation.csv` | 品类翻译表 | 葡萄牙语品类名到英文品类名 |

## 主要表关系

- `olist_orders.customer_id` = `olist_customers.customer_id`
- `olist_order_items.order_id` = `olist_orders.order_id`
- `olist_order_items.product_id` = `olist_products.product_id`
- `olist_order_items.seller_id` = `olist_sellers.seller_id`
- `olist_order_payments.order_id` = `olist_orders.order_id`
- `olist_order_reviews.order_id` = `olist_orders.order_id`
- `olist_products.product_category_name` = `product_category_name_translation.product_category_name`

注意：一条订单可能对应多条订单明细和多次支付，JOIN 时不要直接把金额相加，否则可能重复计算。

## 数据质量与预处理

- `olist_order_reviews_dataset.csv` 中存在非标准转义（例如 `\"`），MySQL 默认把 `\` 当转义符时会把一条记录读成跨行、列错位。`scripts/prepare_olist_reviews_tsv.py` 用 Python 的标准 CSV 解析器读成 7 列后，生成 `processed/olist_order_reviews_clean.tsv`，导入时使用这个 TSV。
- 评论的原始文件使用 CRLF 且包含多行评论；TSV 已统一为 LF，并对制表符、换行、回车、反斜杠做了 MySQL 兼容转义。
- `olist_sellers_dataset.csv` 有一处 `seller_city` 含反斜杠（`rio de janeiro \rio de janeiro`），导入 sellers 时关闭 MySQL 的 `ESCAPED BY` 以保留原值。
