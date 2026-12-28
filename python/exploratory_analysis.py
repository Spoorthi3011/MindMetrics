import pandas as pd
from sqlalchemy import text
from db_connection import get_engine


def load_data():
    engine = get_engine()

    query = text("""
        SELECT
            reporting_period_start,
            reporting_period_end,
            measure_id,
            measure_name,
            measure_value,
            status,
            correction_status
        FROM gold.v_forecasting_dataset
        ORDER BY reporting_period_end
    """)

    try:
        with engine.connect() as connection:
            df = pd.read_sql(query, connection)
    finally:
        engine.dispose()

    df["reporting_period_start"] = pd.to_datetime(
        df["reporting_period_start"]
    )

    df["reporting_period_end"] = pd.to_datetime(
        df["reporting_period_end"]
    )

    df["measure_value"] = pd.to_numeric(
        df["measure_value"], errors="raise"
    )

    return df


def validate_data(df):

    print("\n--- DATASET SHAPE ---")
    print(df.shape)

    print("\n--- DATA TYPES ---")
    print(df.dtypes)

    print("\n--- MISSING VALUES ---")
    print(df.isnull().sum())

    print("\n--- DUPLICATE MONTHS ---")
    print(df["reporting_period_end"].duplicated().sum())

    print("\n--- DATE RANGE ---")
    print(df["reporting_period_end"].min())
    print(df["reporting_period_end"].max())

    print("\n--- METRIC DEFINITIONS ---")
    print(df["measure_name"].value_counts())

    print("\n--- DATE CORRECTIONS ---")
    print(df["correction_status"].value_counts())

    print("\n--- REPORTING STATUS ---")
    print(df["status"].value_counts())

    print("\n--- MISSING MONTHS ---")

    expected_months = pd.period_range(
        start="2016-04",
        end="2026-08",
        freq="M"
    )

    actual_months = pd.PeriodIndex(
        df["reporting_period_end"], freq="M"
    )

    missing_months = expected_months.difference(
        actual_months
    )

    print(missing_months.tolist())

    print("\n--- DESCRIPTIVE STATISTICS ---")

    print(
        df.groupby("measure_name")["measure_value"]
        .describe()
        .T
    )


if __name__ == "__main__":
    df = load_data()
    validate_data(df)