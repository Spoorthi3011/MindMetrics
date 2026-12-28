import os
from pathlib import Path

from dotenv import load_dotenv
from sqlalchemy import create_engine, text, URL

PROJECT_ROOT = Path(__file__).resolve().parents[1]

load_dotenv(PROJECT_ROOT / ".env")


def get_engine():
    url = URL.create(
        drivername="postgresql+psycopg",
        username=os.environ["DB_USER"],
        password=os.environ["DB_PASSWORD"],
        host=os.environ["DB_HOST"],
        port=int(os.environ["DB_PORT"]),
        database=os.environ["DB_NAME"],
    )

    return create_engine(url, pool_pre_ping=True)


def test_connection():
    engine = get_engine()

    try:
        with engine.connect() as connection:
            database = connection.execute(
                text("SELECT current_database()")
            ).scalar_one()

            records = connection.execute(
                text("""
                    SELECT COUNT(*)
                    FROM gold.v_forecasting_dataset
                """)
            ).scalar_one()

            print("DATABASE CONNECTION SUCCESSFUL")
            print(f"Database: {database}")
            print(f"Forecasting records: {records}")

    finally:
        engine.dispose()


if __name__ == "__main__":
    test_connection()