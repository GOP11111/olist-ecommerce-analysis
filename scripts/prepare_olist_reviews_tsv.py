"""把 Olist 评论 CSV 转成 MySQL LOAD DATA 友好的 TSV。

原始评论文件里存在不规范的转义（例如 \" 表示引号），MySQL 在默认
ESCAPED BY '\\' 的设置下会把它当成转义引号，导致一条记录跨行、列错位，
最终报“Incorrect datetime value”。这里先用 Python 的标准 CSV 解析器
把数据读成 7 列，再写出一个转义规则完全可控的 TSV 文件。
"""

from __future__ import annotations

import csv
from pathlib import Path

BASE = Path(__file__).resolve().parents[1]
SRC = BASE / "data" / "olist_brazilian_ecommerce" / "raw" / "olist_order_reviews_dataset.csv"
OUT = BASE / "data" / "olist_brazilian_ecommerce" / "processed" / "olist_order_reviews_clean.tsv"


def escape_field(value: str) -> str:
    """按 MySQL LOAD DATA 的 ESCAPED BY '\\' 规则转义。"""
    return (
        value.replace("\\", "\\\\")
        .replace("\t", "\\t")
        .replace("\n", "\\n")
        .replace("\r", "\\r")
        .replace("\x00", "\\0")
    )


def main() -> None:
    OUT.parent.mkdir(parents=True, exist_ok=True)
    rows = 0

    with SRC.open("r", encoding="utf-8", newline="") as src_file, OUT.open(
        "w", encoding="utf-8", newline=""
    ) as out_file:
        reader = csv.reader(src_file)
        header = next(reader)

        if len(header) != 7:
            raise ValueError(f"unexpected header: {header}")

        out_file.write("\t".join(escape_field(col) for col in header) + "\n")

        for row in reader:
            if len(row) != 7:
                raise ValueError(f"row {rows + 2} has {len(row)} columns, expected 7")
            out_file.write("\t".join(escape_field(col) for col in row) + "\n")
            rows += 1

    # 校验：TSV 的物理行数应为“表头 + 数据行”，每行 7 列，且无未转义的换行。
    physical_lines = 0
    with OUT.open("r", encoding="utf-8", newline="") as out_file:
        for line in out_file:
            physical_lines += 1
            if line.count("\t") != 6:
                raise ValueError(f"bad column count at TSV line {physical_lines}")
            if "\r" in line:
                raise ValueError(f"raw CR found at TSV line {physical_lines}")

    if physical_lines != rows + 1:
        raise ValueError(
            f"expected {rows + 1} physical lines, got {physical_lines}"
        )

    print(f"source rows: {rows}")
    print(f"TSV rows (without header): {physical_lines - 1}")
    print(f"output: {OUT}")


if __name__ == "__main__":
    main()
