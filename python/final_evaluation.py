import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
import matplotlib.ticker as ticker
import matplotlib.dates as mdates

from statsmodels.tsa.statespace.sarimax import SARIMAX

from forecasting_models import (
    prepare_series,
    evaluate_model
)

from trend_analysis import REPORTS


def fit_final_model(train):

    scale = 1_000_000

    model = SARIMAX(
        train / scale,
        order=(0, 1, 1),
        seasonal_order=(0, 1, 1, 12)
    )

    fitted = model.fit(
        disp=False,
        maxiter=300
    )

    if not fitted.mle_retvals.get("converged", False):
        raise RuntimeError("SARIMA failed to converge")

    return fitted


def plot_results(train, results):

    fig, ax = plt.subplots(
        figsize=(14, 7),
        layout="constrained"
    )

    ax.plot(
        train.index[-24:],
        train.iloc[-24:],
        color="#64748B",
        linewidth=2,
        label="Training history"
    )

    ax.plot(
        results.index,
        results["Actual"],
        marker="o",
        color="#005EB8",
        linewidth=2,
        label="Actual observations"
    )

    ax.plot(
        results.index,
        results["Forecast"],
        marker="s",
        linestyle="--",
        color="#007F3B",
        linewidth=2,
        label="SARIMA forecast"
    )

    ax.fill_between(
        results.index,
        results["Lower_95"].to_numpy(),
        results["Upper_95"].to_numpy(),
        color="#007F3B",
        alpha=0.15,
        label="95% prediction interval"
    )

    ax.axvline(
        results.index[0],
        color="#ED8B00",
        linestyle=":",
        label="Test period begins"
    )

    ax.set_title(
        "MindMetrics | Historical SARIMA Forecast Evaluation",
        fontsize=17,
        fontweight="bold",
        color="#003B5C"
    )

    ax.set_ylabel("People in contact with services")

    ax.yaxis.set_major_formatter(
        ticker.StrMethodFormatter("{x:,.0f}")
    )

    ax.xaxis.set_major_locator(
        mdates.MonthLocator(interval=3)
    )

    ax.xaxis.set_major_formatter(
        mdates.DateFormatter("%b %Y")
    )

    ax.tick_params(axis="x", rotation=35)

    ax.grid(alpha=0.2)

    ax.spines["top"].set_visible(False)
    ax.spines["right"].set_visible(False)

    ax.legend(frameon=False)

    fig.savefig(
        REPORTS / "07_final_forecast.png",
        dpi=300,
        bbox_inches="tight"
    )

    plt.show()


if __name__ == "__main__":

    train, validation, test = prepare_series()

    final_train = pd.concat(
        [train, validation]
    ).asfreq("ME")

    assert len(final_train) == 96
    assert len(test) == 12
    assert final_train.index.max() < test.index.min()

    print("\n--- FINAL DATA SPLIT ---")
    print("Training observations:", len(final_train))
    print("Testing observations:", len(test))

    fitted = fit_final_model(final_train)

    forecast = fitted.get_forecast(
        steps=len(test)
    )

    scale = 1_000_000

    predictions = forecast.predicted_mean * scale

    intervals = forecast.conf_int(
        alpha=0.05
    ) * scale

    assert predictions.index.equals(test.index)

    results = pd.DataFrame({
        "Actual": test,
        "Forecast": predictions,
        "Lower_95": intervals.iloc[:, 0],
        "Upper_95": intervals.iloc[:, 1]
    })

    results["Error"] = (
        results["Actual"] - results["Forecast"]
    )

    results["Absolute_Error"] = (
        results["Error"].abs()
    )

    results["APE_pct"] = (
        results["Absolute_Error"]
        / results["Actual"] * 100
    )

    results["Within_95_Interval"] = (
        (results["Actual"] >= results["Lower_95"])
        &
        (results["Actual"] <= results["Upper_95"])
    )

    sarima_metrics = evaluate_model(
        "SARIMA",
        test,
        predictions
    )

    naive_predictions = np.repeat(
        final_train.iloc[-1],
        len(test)
    )

    naive_metrics = evaluate_model(
        "Naive",
        test,
        naive_predictions
    )

    metrics_df = pd.DataFrame([
        sarima_metrics,
        naive_metrics
    ])

    improvement = (
        1 - sarima_metrics["MAE"]
        / naive_metrics["MAE"]
    ) * 100

    coverage = (
        results["Within_95_Interval"].mean() * 100
    )

    print("\n--- FINAL TEST RESULTS ---")
    print(metrics_df.round(3).to_string(index=False))

    print(
        f"\nMAE improvement vs naive: "
        f"{improvement:.2f}%"
    )

    print(
        f"Prediction interval coverage: "
        f"{coverage:.2f}%"
    )

    print(
        f"Mean forecast error: "
        f"{results['Error'].mean():,.2f}"
    )

    print("\n--- MONTHLY PREDICTIONS ---")
    print(results.round(2).to_string())

    results.to_csv(
        REPORTS / "08_final_test_predictions.csv",
        index_label="reporting_period_end"
    )

    metrics_df.to_csv(
        REPORTS / "09_final_test_metrics.csv",
        index=False
    )

    print("\nEvaluation reports saved.")

    plot_results(final_train, results)