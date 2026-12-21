"""Generate Day 3 charts from the SQL result CSVs.

Requires matplotlib:
    python -m pip install matplotlib
Run from any directory:
    python scripts/plot_day03.py
"""

from __future__ import annotations

import csv
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt


BASE = Path(__file__).resolve().parents[1]
OUT = BASE / "outputs"

SEGMENT_LABELS = {
    "high_value": "High value",
    "at_risk_high_value": "At-risk high value",
    "new_or_potential": "New / potential",
    "churn_risk": "Churn risk",
    "general": "General",
}


def read_rows(name: str) -> list[dict[str, str]]:
    with (OUT / name).open("r", encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def plot_rfm() -> None:
    rows = read_rows("day03_rfm_segments.csv")
    rows.sort(key=lambda r: int(r["customer_count"]), reverse=True)

    labels = [SEGMENT_LABELS.get(r["segment"], r["segment"]) for r in rows]
    shares = [float(r["customer_share_pct"]) for r in rows]
    counts = [int(r["customer_count"]) for r in rows]

    fig, ax = plt.subplots(figsize=(9, 4.5), dpi=160)
    bars = ax.barh(labels, shares, color="#4C78A8")
    ax.invert_yaxis()
    ax.set_xlim(0, max(shares) * 1.25)
    ax.set_xlabel("Share of customers (%)")
    ax.set_title("RFM customer segments: share of customers")
    ax.spines["top"].set_visible(False)
    ax.spines["right"].set_visible(False)

    for bar, count, share in zip(bars, counts, shares):
        ax.text(
            share + max(shares) * 0.015,
            bar.get_y() + bar.get_height() / 2,
            f"{share:.2f}%  ({count:,})",
            va="center",
            fontsize=9,
        )

    fig.tight_layout()
    fig.savefig(OUT / "day03_rfm_segments.png", bbox_inches="tight")
    plt.close(fig)


def plot_m1_retention() -> None:
    rows = read_rows("day03_m1_retention.csv")
    months = [r["cohort_month"] for r in rows]
    rates = [float(r["m1_retention_pct"]) for r in rows]

    fig, ax = plt.subplots(figsize=(11, 4.5), dpi=160)
    bars = ax.bar(months, rates, color="#F58518")
    ax.set_ylim(0, max(rates) * 1.25)
    ax.set_ylabel("M1 retention (%)")
    ax.set_title("Month-1 retention by acquisition cohort")
    ax.tick_params(axis="x", rotation=45)
    ax.spines["top"].set_visible(False)
    ax.spines["right"].set_visible(False)

    for bar, rate in zip(bars, rates):
        ax.text(
            bar.get_x() + bar.get_width() / 2,
            rate + max(rates) * 0.02,
            f"{rate:.2f}%",
            ha="center",
            va="bottom",
            fontsize=7,
        )

    fig.tight_layout()
    fig.savefig(OUT / "day03_m1_retention.png", bbox_inches="tight")
    plt.close(fig)


def main() -> None:
    OUT.mkdir(exist_ok=True)
    plot_rfm()
    plot_m1_retention()
    print(f"Charts written to {OUT}")


if __name__ == "__main__":
    main()
