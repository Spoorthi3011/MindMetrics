import pandas as pd
import matplotlib.pyplot as plt
import matplotlib.ticker as ticker
import matplotlib.dates as mdates

from pathlib import Path
from exploratory_analysis import load_data


ROOT = Path(__file__).resolve().parents[1]
REPORTS = ROOT / "reports"

REPORTS.mkdir(exist_ok=True)


def prepare_data(df):

    df = df.sort_values(
        "reporting_period_end"
    ).copy()

    historical = df[
        df["measure_name"] ==
        "People in contact with services at the end of the reporting period"
    ].copy()

    recent = df[
        df["measure_name"] ==
        "People with an open referral with services at the end of the reporting period"
    ].copy()

    if len(historical) != 108 or len(recent) != 17:
        raise ValueError("Unexpected series lengths")

    historical["rolling_12m"] = (
        historical["measure_value"]
        .rolling(window=12)
        .mean()
    )

    recent["rolling_3m"] = (
        recent["measure_value"]
        .rolling(window=3)
        .mean()
    )

    recent["mom_growth_pct"] = (
        recent["measure_value"]
        .pct_change() * 100
    )

    return historical, recent


def plot_trends(historical, recent):

    fig, axes = plt.subplots(
        2, 1,
        figsize=(14, 10),
        layout="constrained"
    )

    fig.suptitle(
        "MindMetrics | NHS England Mental Health Trends",
        fontsize=19,
        fontweight="bold",
        color="#003B5C"
    )

    axes[0].plot(
        historical["reporting_period_end"],
        historical["measure_value"],
        color="#005EB8",
        linewidth=2,
        label="Monthly observations"
    )

    axes[0].plot(
        historical["reporting_period_end"],
        historical["rolling_12m"],
        color="#ED8B00",
        linewidth=2.5,
        label="12-month moving average"
    )

    axes[0].set_title(
        "People in contact with services | Apr 2016 – Mar 2025",
        loc="left",
        fontweight="bold"
    )

    axes[1].plot(
        recent["reporting_period_end"],
        recent["measure_value"],
        marker="o",
        color="#007F3B",
        linewidth=2,
        label="Monthly observations"
    )

    axes[1].plot(
        recent["reporting_period_end"],
        recent["rolling_3m"],
        color="#ED8B00",
        linewidth=2.5,
        label="3-month moving average"
    )

    axes[1].set_title(
        "People with open referrals | Apr 2025 – Aug 2026",
        loc="left",
        fontweight="bold"
    )

    axes[1].xaxis.set_major_locator(
        mdates.MonthLocator(interval=2)
    )

    axes[1].xaxis.set_major_formatter(
        mdates.DateFormatter("%b %Y")
    )

    for ax in axes:

        ax.yaxis.set_major_formatter(
            ticker.StrMethodFormatter("{x:,.0f}")
        )

        ax.set_ylabel("Reported people")
        ax.grid(axis="y", alpha=0.25)
        ax.legend(frameon=False)

        ax.spines["top"].set_visible(False)
        ax.spines["right"].set_visible(False)

    plt.savefig(
        REPORTS / "01_mental_health_trends.png",
        dpi=300,
        bbox_inches="tight"
    )

    plt.show()


if __name__ == "__main__":

    df = load_data()

    historical, recent = prepare_data(df)

    print("\nHistorical observations:", len(historical))
    print("Recent observations:", len(recent))

    print("\nRecent trend analysis:")

    print(
        recent[
            [
                "reporting_period_end",
                "measure_value",
                "rolling_3m",
                "mom_growth_pct"
            ]
        ].round(2).to_string(index=False)
    )

    plot_trends(historical, recent)