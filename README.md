# MindMetrics | Mental health services in England

[Open the five-page Power BI report (PDF)](docs/MindMetrics.pdf) · [Download the interactive Power BI report (.pbix)](https://github.com/Spoorthi3011/MindMetrics/raw/refs/heads/main/powerbi/MindMetrics.pbix)

In August 2026, 2.34 million people in England had open mental health referrals. How long were people waiting, how did detention rates vary across groups, and where could gaps in reporting affect comparisons?

I used PostgreSQL to organise NHS England statistics, Python to evaluate forecasts and Power BI to explore these questions.

![National overview of open referrals, attended contacts and early intervention waiting times](docs/page-1.png)

## Reading the dashboard

| Page | What to look for |
| --- | --- |
| [National overview](docs/page-1.png) | Of 3,702 referrals waiting for early intervention in psychosis, 2,930 had waited over two weeks. The EIP figures use a 92-day reporting window. |
| [Provider performance](docs/page-2.png) | Three-month new referral figures were available for 403 of 464 providers. The other 61 were suppressed. |
| [Health inequalities](docs/page-3.png) | The reported detention rate was 11.63 per 100,000 in the most deprived decile and 3.44 in the least deprived, a ratio of 3.38. This comparison is descriptive. |
| [Forecast evaluation](docs/page-4.png) | The historical test and the three-month projection use different series and evaluation periods. |
| [Data quality](docs/page-5.png) | Across 797,159 reporting records, 79.56% were suppressed, 33 were missing and none were flagged invalid. The chart rounds the missing count to 0K. |

Suppressed values cannot be treated as zero. The provider percentage covers a single measure, while the quality page covers a much wider set of reporting records. The PDF shows the visible rows of scrollable tables.

## Forecasting decisions

**Historical test — people in contact with services.** SARIMA had the lowest validation MAE among five candidates (42,563). On the separate April 2024 to March 2025 test, MAE was 23,622 versus 63,657 for the naive baseline, a 62.89% reduction. MAPE was 1.17%. All 12 observations fell within the 95% prediction intervals. Twelve months provide limited evidence about future interval coverage.

**August 2026 projection — people with open referrals.** Drift had the lowest rolling validation MAE (50,429) among three recent models. With only 17 monthly observations, these projections are exploratory.

| Forecast month | Projected people |
| --- | ---: |
| September 2026 | 2,348,864 |
| October 2026 | 2,360,866 |
| November 2026 | 2,372,868 |

## Inspect the analysis

- [PostgreSQL view](sql/health_inequalities.sql) defines the demographic groups, sorting and unknown flags. It requires the existing silver.monthly_statistics table and gold schema. Counts and rates are separate measures. Do not sum rates across groups.
- Run `python checks/check_metrics.py` with Python 3 to verify six calculations using embedded aggregate figures. This check does not retrain the models.

## Code and results

| Stage | Code | Output |
| --- | --- | --- |
| PostgreSQL setup and ingestion | [Schema](sql/01_setup/mindmetrics_schema.sql) · [Time series loader](sql/02_ingestion/load_time_series.ps1) · [SQL import](sql/02_ingestion/load_time_series.sql) | Local PostgreSQL database |
| Time series diagnostics | [Trend analysis](python/trend_analysis.py) · [Stationarity tests](python/stationarity_diagnostics.py) | [Monthly trends](reports/01_mental_health_trends.png) · [Diagnostics](reports/04_stationarity_diagnostics.csv) |
| Historical forecasting | [Model comparison](python/forecasting_models.py) · [Final evaluation](python/final_evaluation.py) | [Validation](reports/05_model_comparison.csv) · [Test predictions](reports/08_final_test_predictions.csv) · [Test metrics](reports/09_final_test_metrics.csv) |
| Recent projections | [Rolling validation and forecasting](python/recent_forecasting.py) | [Model comparison](reports/10_recent_model_comparison.csv) · [Three-month forecast](reports/11_recent_forecast.csv) |

The [Python scripts](python/) use [these dependencies](requirements.txt). To run the database-backed analysis, supply the source data and configure the environment variables in [db_connection.py](python/db_connection.py) locally. Raw source files and local credentials are excluded. The PDF and [saved outputs](reports/) can be reviewed without database access.

## Open and refresh the Power BI report

Open [MindMetrics.pbix](powerbi/MindMetrics.pbix) in Power BI Desktop to explore the saved data. Skip refresh if you only want to browse the five pages.

- **Forecast CSVs** — Download or clone the repository. In Power Query Editor, go to **Home → Manage Parameters** and set `ReportsFolder` to the full path of the extracted `reports` folder, including the final backslash. The default is `C:\MindMetrics\reports\`. Choose **Close & Apply**. All five CSV queries use this parameter.
- **Full refresh** — The other seven queries require a populated PostgreSQL database. The workbook points to `mindmetrics` on `localhost:5432`. Use **Data source settings** to change the connection and enter your own credentials. The `gold` schema must provide `v_core_kpis`, `v_data_quality`, `v_eip_waiting`, `v_forecasting_dataset`, `v_national_performance`, `v_provider_performance` and `v_health_inequalities`. The CSV files alone cannot refresh these queries.

**Source** — NHS England, Mental Health Services Data Set (MHSDS), August 2026 reporting and historical series. [NHS England mental health statistics](https://digital.nhs.uk/data-and-information/publications/statistical/mental-health-services-monthly-statistics). Contains public sector information licensed under the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/).

Independent analysis by Spoorthi Jolakula Suresh.
