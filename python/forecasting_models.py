import numpy as np
import pandas as pd

from sklearn.metrics import (
    mean_absolute_error,
    root_mean_squared_error,
    mean_absolute_percentage_error
)

from statsmodels.tsa.holtwinters import (
    Holt,
    ExponentialSmoothing
)

from statsmodels.tsa.statespace.sarimax import SARIMAX

from exploratory_analysis import load_data
from trend_analysis import prepare_data, REPORTS


def prepare_series():

    df = load_data()

    historical, recent = prepare_data(df)

    series = (
        historical
        .set_index("reporting_period_end")
        ["measure_value"]
        .sort_index()
        .asfreq("ME")
    )

    assert len(series) == 108
    assert series.notna().all()
    assert series.index.is_unique

    train = series.iloc[:84]
    validation = series.iloc[84:96]
    test = series.iloc[96:]

    return train, validation, test


def evaluate_model(name, actual, predicted):

    predicted = np.asarray(predicted, dtype=float)

    if len(actual) != len(predicted):
        raise ValueError("Prediction length mismatch")

    if not np.isfinite(predicted).all():
        raise ValueError("Invalid predictions")

    mae = mean_absolute_error(actual, predicted)

    rmse = root_mean_squared_error(actual, predicted)

    mape = (
        mean_absolute_percentage_error(
            actual, predicted
        ) * 100
    )

    return {
        "Model": name,
        "MAE": mae,
        "RMSE": rmse,
        "MAPE_pct": mape
    }


def generate_forecasts(train, horizon):

    forecasts = {}

    # Model 1: Naive

    forecasts["Naive"] = np.repeat(
        train.iloc[-1],
        horizon
    )

    # Model 2: Seasonal Naive

    forecasts["Seasonal Naive"] = np.resize(
        train.iloc[-12:].to_numpy(),
        horizon
    )

    # Model 3: Holt Linear Trend

    holt = Holt(
        train,
        initialization_method="estimated"
    ).fit(optimized=True)

    forecasts["Holt Linear"] = holt.forecast(horizon)

    # Model 4: Holt-Winters

    hw = ExponentialSmoothing(
        train,
        trend="add",
        seasonal="add",
        seasonal_periods=12,
        initialization_method="estimated"
    ).fit(optimized=True)

    forecasts["Holt-Winters"] = hw.forecast(horizon)

    # Model 5: SARIMA
    # Scale to millions for numerical stability

    scale = 1_000_000

    sarima = SARIMAX(
        train / scale,
        order=(0, 1, 1),
        seasonal_order=(0, 1, 1, 12)
    ).fit(
        disp=False,
        maxiter=300
    )

    if not sarima.mle_retvals.get("converged", False):
        raise RuntimeError("SARIMA did not converge")

    forecasts["SARIMA"] = (
        sarima.forecast(horizon) * scale
    )

    return forecasts


if __name__ == "__main__":

    train, validation, test = prepare_series()

    print("\n--- DATA SPLIT ---")
    print("Training:", len(train))
    print("Validation:", len(validation))
    print("Testing:", len(test))

    forecasts = generate_forecasts(
        train, len(validation)
    )

    results = []

    predictions = pd.DataFrame(
        {"Actual": validation}
    )

    for name, predicted in forecasts.items():

        metrics = evaluate_model(
            name,
            validation,
            predicted
        )

        results.append(metrics)

        predictions[name] = np.asarray(predicted)

    results_df = (
        pd.DataFrame(results)
        .sort_values("MAE")
        .reset_index(drop=True)
    )

    print("\n--- VALIDATION RESULTS ---\n")

    print(
        results_df.round(3).to_string(index=False)
    )

    print("\nBest validation model:")
    print(results_df.iloc[0]["Model"])

    results_df.to_csv(
        REPORTS / "05_model_comparison.csv",
        index=False
    )

    predictions.to_csv(
        REPORTS / "06_validation_predictions.csv",
        index_label="reporting_period_end"
    )

    print("\nReports saved successfully.")