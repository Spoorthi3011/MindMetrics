import numpy as np
import pandas as pd

from exploratory_analysis import load_data
from trend_analysis import prepare_data, REPORTS


def forecast_models(history, horizon=3):

    values = np.asarray(history, dtype=float)

    drift = (
        (values[-1] - values[0])
        / (len(values) - 1)
    )

    return {
        "Naive": np.repeat(values[-1], horizon),

        "Moving Average": np.repeat(
            values[-3:].mean(), horizon
        ),

        "Drift": (
            values[-1]
            + np.arange(1, horizon + 1) * drift
        )
    }


if __name__ == "__main__":

    df = load_data()

    historical, recent = prepare_data(df)

    series = (
        recent
        .set_index("reporting_period_end")
        ["measure_value"]
        .sort_index()
        .asfreq("ME")
    )

    assert len(series) == 17
    assert series.notna().all()

    horizon = 3
    errors = []

    for end in range(8, len(series) - horizon + 1):

        train = series.iloc[:end]

        actual = series.iloc[
            end:end + horizon
        ]

        forecasts = forecast_models(train, horizon)

        for model, predictions in forecasts.items():

            for step in range(horizon):

                errors.append({
                    "Model": model,
                    "Origin": train.index[-1],
                    "Horizon": step + 1,
                    "Actual": actual.iloc[step],
                    "Forecast": predictions[step],
                    "Absolute_Error": abs(
                        actual.iloc[step]
                        - predictions[step]
                    )
                })

    errors_df = pd.DataFrame(errors)

    comparison = (
        errors_df
        .groupby("Model")["Absolute_Error"]
        .mean()
        .sort_values()
        .reset_index(name="MAE")
    )

    print("\n--- ROLLING VALIDATION ---")
    print(comparison.round(2).to_string(index=False))

    best_model = comparison.iloc[0]["Model"]

    predictions = forecast_models(
        series, horizon
    )[best_model]

    future_dates = pd.date_range(
        start=series.index[-1] + pd.offsets.MonthEnd(1),
        periods=horizon,
        freq="ME"
    )

    results = pd.DataFrame({
        "Reporting_Month": future_dates,
        "Forecast": np.rint(predictions).astype(int),
        "Model": best_model,
        "Forecast_Origin": series.index[-1]
    })

    print("\n--- THREE MONTH FORECAST ---")
    print(results.to_string(index=False))

    comparison.to_csv(
        REPORTS / "10_recent_model_comparison.csv",
        index=False
    )

    results.to_csv(
        REPORTS / "11_recent_forecast.csv",
        index=False
    )

    errors_df.to_csv(
        REPORTS / "12_rolling_validation.csv",
        index=False
    )

    print("\nRecent forecasting reports saved.")