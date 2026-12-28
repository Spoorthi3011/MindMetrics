import pandas as pd

from statsmodels.tsa.stattools import adfuller, kpss

from exploratory_analysis import load_data
from trend_analysis import prepare_data, REPORTS


def run_diagnostics(series, name, regression="c"):

    series = series.dropna()

    adf_result = adfuller(
        series,
        regression=regression,
        autolag="AIC",
        result_object=False
    )

    kpss_result = kpss(
        series,
        regression=regression,
        nlags="auto"
        results_object=False
    )

    return {
        "Series": name,
        "Observations": len(series),
        "ADF Statistic": round(adf_result[0], 5),
        "ADF P-value": round(adf_result[1], 5),
        "ADF Lags": adf_result[2],
        "KPSS Statistic": round(kpss_result[0], 5),
        "KPSS P-value": round(kpss_result[1], 5),
        "KPSS Lags": kpss_result[2]
    }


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

    results = [
        run_diagnostics(
            train,
            "Original"
        ),

        run_diagnostics(
            train,
            "Original with trend",
            regression="ct"
        ),

        run_diagnostics(
            train.diff(),
            "First difference"
        ),

        run_diagnostics(
            train.diff(12),
            "Seasonal difference"
        ),

        run_diagnostics(
            train.diff().diff(12),
            "First + seasonal difference"
        ),

        run_diagnostics(
            train.diff().diff(),
            "Second difference"
        )
    ]

    results_df = pd.DataFrame(results)

    print("\n--- STATIONARITY DIAGNOSTICS ---\n")

    print(results_df.to_string(index=False))

    results_df.to_csv(
        REPORTS / "04_stationarity_diagnostics.csv",
        index=False
    )

    print("\nDiagnostics report saved.")