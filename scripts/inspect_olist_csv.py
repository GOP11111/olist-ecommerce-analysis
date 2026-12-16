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
        with path.open("rb") as f:
            head = f.read(65536)

        encoding = "utf-8-sig" if head.startswith(b"\xef\xbb\xbf") else "utf-8"
        crlf = b"\r\n" in head

        with path.open("r", encoding=encoding, newline="") as f:
            reader = csv.reader(f)
            header = next(reader)
            rows = 0
            max_lengths = [0] * len(header)
            empty_counts = [0] * len(header)

            for row in reader:
                rows += 1
                for i, value in enumerate(row):
                    if value == "":
                        empty_counts[i] += 1
                    elif len(value) > max_lengths[i]:
                        max_lengths[i] = len(value)

        print(f"\n{path.name} | rows={rows} | cols={len(header)} "
              f"| line_end={'CRLF' if crlf else 'LF'} "
              f"| bom={head.startswith(b'\xef\xbb\xbf')}")
        for name, max_len, empty in zip(header, max_lengths, empty_counts):
            print(f"  {name}: max_len={max_len}, empty={empty}")


if __name__ == "__main__":
    main()
