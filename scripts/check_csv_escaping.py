"""快速检查其余 CSV 是否有反斜杠、双引号或换行，避免再次导入时踩坑。"""

from __future__ import annotations

import csv
from pathlib import Path

ROOT = (
    Path(__file__).resolve().parents[1]
    / "data"
    / "olist_brazilian_ecommerce"
    / "raw"
)


def main() -> None:
    for path in sorted(ROOT.glob("*.csv")):
        if path.name == "olist_order_reviews_dataset.csv":
            continue

        with path.open("r", encoding="utf-8", newline="") as f:
            reader = csv.reader(f)
            header = next(reader)
            rows = 0
            backslash_fields = 0
            quote_fields = 0
            newline_fields = 0

            for row in reader:
                rows += 1
                for index, value in enumerate(row):
                    if "\\" in value:
                        backslash_fields += 1
                        print(
                            f"  {path.name} row={rows} "
                            f"column={header[index] if index < len(header) else index} "
                            f"value={ascii(value)}"
                        )
                    if '"' in value:
                        quote_fields += 1
                    if "\n" in value or "\r" in value:
                        newline_fields += 1

        print(
            f"{path.name}: rows={rows}, "
            f"fields_with_backslash={backslash_fields}, "
            f"fields_with_quote={quote_fields}, "
            f"fields_with_newline={newline_fields}"
        )


if __name__ == "__main__":
    main()
