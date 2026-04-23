#!/usr/bin/env python3

from pathlib import Path
import csv
import matplotlib.pyplot as plt

BASE_DIR = Path("bench")
CHARTS_DIR = BASE_DIR / "charts"
PAUSE_CSV = BASE_DIR / "pause-sweep-results.csv"
OUTPUT_CHART = CHARTS_DIR / "di_convergence_per_pause.png"


def parse_number(value: str):
    try:
        if "." in value:
            return float(value)
        return int(value)
    except Exception:
        return value


def read_csv(path: Path):
    rows = []
    with path.open(newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        for row in reader:
            rows.append({k: parse_number(v) for k, v in row.items()})
    return rows


def is_number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def plot_pause_chart(rows):
    usable = [
        r for r in rows
        if r.get("result") == "PASS"
        and is_number(r.get("pause_between_waves"))
        and is_number(r.get("convergence_seconds"))
        and is_number(r.get("waves"))
    ]

    if not usable:
        print("No usable pause sweep rows found.")
        return

    grouped = {}
    for r in usable:
        grouped.setdefault(r["waves"], []).append(r)

    plt.figure(figsize=(10, 6))

    for waves in sorted(grouped.keys()):
        series = sorted(grouped[waves], key=lambda r: r["pause_between_waves"])
        x = [r["pause_between_waves"] for r in series]
        y = [r["convergence_seconds"] for r in series]
        plt.plot(x, y, marker="o", label=f"{waves} waves")

    pause_values = sorted({r["pause_between_waves"] for r in usable})
    plt.xticks(pause_values)
    plt.xlabel("Pause between waves (seconds)")
    plt.ylabel("DI convergence time (seconds)")
    plt.title("Data Index convergence per pause")
    plt.grid(True)
    plt.legend()
    plt.tight_layout()
    plt.savefig(OUTPUT_CHART, dpi=200)
    plt.close()

    print(f"Created {OUTPUT_CHART}")


def main():
    CHARTS_DIR.mkdir(parents=True, exist_ok=True)

    if not PAUSE_CSV.exists():
        print(f"Missing {PAUSE_CSV}")
        return

    pause_rows = read_csv(PAUSE_CSV)
    plot_pause_chart(pause_rows)


if __name__ == "__main__":
    main()
