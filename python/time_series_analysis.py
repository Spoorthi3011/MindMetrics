import matplotlib.pyplot as plt
import matplotlib.ticker as ticker

from statsmodels.tsa.seasonal import STL
from statsmodels.tsa.stattools import adfuller
from statsmodels.graphics.tsaplots import plot_acf

from exploratory_analysis import load_data
from trend_analysis import prepare_data, REPORTS


def stationarity_test(series, label):

    result = adfuller(
        series.dropna(),
        autolag="AIC"
        result_object=False
    )

    print(f"\n--- {label} ---")
    print(f"ADF Statistic: {result[0]:.6f}")
    print(f"P-value: {result[1]:.6f}")
    print(f"Lags used: {result[2]}")
    print(f"Observations used: {result[3]}")

    print("Critical values:")

    for key, value in result[4].items():
        print(f"{key}: {value:.4f}")

    if result[1] < 0.05:
        print("Reject unit-root null hypothesis")
    else:
        print("Cannot reject unit-root null hypothesis")


def decompose_series(series):

    model = STL(
        series,
        period=12,
        robust=True
    )

    result = model.fit()

    fig, axes = plt.subplots(
        4, 1,
        figsize=(14, 11),
        sharex=True,
        layout="constrained"
    )

    components = [
        (series, "Observed", "#005EB8"),
        (result.trend, "Trend", "#007F3B"),
        (result.seasonal, "Seasonality", "#ED8B00"),
        (result.resid, "Residual", "#6B4C9A")
    ]

    for ax, (values, label, colour) in zip(
        axes, components
    ):
        ax.plot(
            values.index,
            values,
            color=colour,
            linewidth=1.8
        )

        ax.set_title(
            label,
            loc="left",
            fontweight="bold"
        )

        ax.yaxis.set_major_formatter(
            ticker.StrMethodFormatter("{x:,.0f}")
        )

        ax.grid(alpha=0.25)
        ax.spines["top"].set_visible(False)
        ax.spines["right"].set_visible(False)

    fig.suptitle(
        "MindMetrics | STL Decomposition – Training Data",
        fontsize=18,
        fontweight="bold",
        color="#003B5C"
    )

    fig.savefig(
        REPORTS / "02_stl_decomposition.png",
        dpi=300,
        bbox_inches="tight"
    )

    plt.show()


def autocorrelation_analysis(series):

    fig, axes = plt.subplots(
        2, 1,
        figsize=(13, 8),
        layout="constrained"
    )

    plot_acf(
        series,
        lags=36,
        ax=axes[0],
        zero=False
    )

    axes[0].set_title(
        "Autocorrelation – Original Series"
    )

    plot_acf(
        series.diff().dropna(),
        lags=36,
        ax=axes[1],
        zero=False
    )

    axes[1].set_title(
        "Autocorrelation – First Difference"
    )

    fig.savefig(
        REPORTS / "03_autocorrelation.png",
        dpi=300,
        bbox_inches="tight"
    )

    plt.show()


if __name__ == "__main__":

    df = load_data()

    historical, recent = prepare_data(df)

    series = (
        historical
        .set_index("reporting_period_end")
        ["measure_value"]
        .asfreq("ME")
    )

    train = series.iloc[:84]
    validation = series.iloc[84:96]
    test = series.iloc[96:]

    print("Training observations:", len(train))
    print("Validation observations:", len(validation))
    print("Testing observations:", len(test))

    assert len(train) == 84
    assert len(validation) == 12
    assert len(test) == 12
    assert not series.isna().any()

    stationarity_test(
        train,
        "Original Training Series"
    )

    stationarity_test(
        train.diff().dropna(),
        "First Differenced Training Series"
    )

    decompose_series(train)

    autocorrelation_analysis(train)