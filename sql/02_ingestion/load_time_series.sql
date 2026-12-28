\set ON_ERROR_STOP on
BEGIN;
\echo Loading MHSDS Time_Series_data_Apr_2016_MarFinal_2023.csv
TRUNCATE TABLE staging.statistics_import;
\copy staging.statistics_import FROM 'C:/Users/Spoorthi/MindMetrics/data/raw/MHSDS Time_Series_data_April_2016_Mar_Final_2026_Apr_Aug_26_Perf/MHSDS Time_Series_data_April_2016_Mar_Final_2026_Apr_Aug_26_Perf/MHSDS Time_Series_data_Apr_2016_MarFinal_2023.csv' WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8')
DELETE FROM bronze.time_series WHERE source_file = 'MHSDS Time_Series_data_Apr_2016_MarFinal_2023.csv';
INSERT INTO bronze.time_series SELECT s.*, 'MHSDS Time_Series_data_Apr_2016_MarFinal_2023.csv', NOW() FROM staging.statistics_import s;
SELECT 'MHSDS Time_Series_data_Apr_2016_MarFinal_2023.csv' AS source_file, COUNT(*) AS loaded_rows FROM bronze.time_series WHERE source_file = 'MHSDS Time_Series_data_Apr_2016_MarFinal_2023.csv';
\echo Loading MHSDS Time_Series_data_Apr_2023_MarFinal_2024.csv
TRUNCATE TABLE staging.statistics_import;
\copy staging.statistics_import FROM 'C:/Users/Spoorthi/MindMetrics/data/raw/MHSDS Time_Series_data_April_2016_Mar_Final_2026_Apr_Aug_26_Perf/MHSDS Time_Series_data_April_2016_Mar_Final_2026_Apr_Aug_26_Perf/MHSDS Time_Series_data_Apr_2023_MarFinal_2024.csv' WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8')
DELETE FROM bronze.time_series WHERE source_file = 'MHSDS Time_Series_data_Apr_2023_MarFinal_2024.csv';
INSERT INTO bronze.time_series SELECT s.*, 'MHSDS Time_Series_data_Apr_2023_MarFinal_2024.csv', NOW() FROM staging.statistics_import s;
SELECT 'MHSDS Time_Series_data_Apr_2023_MarFinal_2024.csv' AS source_file, COUNT(*) AS loaded_rows FROM bronze.time_series WHERE source_file = 'MHSDS Time_Series_data_Apr_2023_MarFinal_2024.csv';
\echo Loading MHSDS Time_Series_data_Apr_24_Mar_2025_Final.csv
TRUNCATE TABLE staging.statistics_import;
\copy staging.statistics_import FROM 'C:/Users/Spoorthi/MindMetrics/data/raw/MHSDS Time_Series_data_April_2016_Mar_Final_2026_Apr_Aug_26_Perf/MHSDS Time_Series_data_April_2016_Mar_Final_2026_Apr_Aug_26_Perf/MHSDS Time_Series_data_Apr_24_Mar_2025_Final.csv' WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8')
DELETE FROM bronze.time_series WHERE source_file = 'MHSDS Time_Series_data_Apr_24_Mar_2025_Final.csv';
INSERT INTO bronze.time_series SELECT s.*, 'MHSDS Time_Series_data_Apr_24_Mar_2025_Final.csv', NOW() FROM staging.statistics_import s;
SELECT 'MHSDS Time_Series_data_Apr_24_Mar_2025_Final.csv' AS source_file, COUNT(*) AS loaded_rows FROM bronze.time_series WHERE source_file = 'MHSDS Time_Series_data_Apr_24_Mar_2025_Final.csv';
\echo Loading MHSDS Time_Series_data_Apr_25_Mar_2026_Final.csv
TRUNCATE TABLE staging.statistics_import;
\copy staging.statistics_import FROM 'C:/Users/Spoorthi/MindMetrics/data/raw/MHSDS Time_Series_data_April_2016_Mar_Final_2026_Apr_Aug_26_Perf/MHSDS Time_Series_data_April_2016_Mar_Final_2026_Apr_Aug_26_Perf/MHSDS Time_Series_data_Apr_25_Mar_2026_Final.csv' WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8')
DELETE FROM bronze.time_series WHERE source_file = 'MHSDS Time_Series_data_Apr_25_Mar_2026_Final.csv';
INSERT INTO bronze.time_series SELECT s.*, 'MHSDS Time_Series_data_Apr_25_Mar_2026_Final.csv', NOW() FROM staging.statistics_import s;
SELECT 'MHSDS Time_Series_data_Apr_25_Mar_2026_Final.csv' AS source_file, COUNT(*) AS loaded_rows FROM bronze.time_series WHERE source_file = 'MHSDS Time_Series_data_Apr_25_Mar_2026_Final.csv';
\echo Loading MHSDS Time_Series_data_Apr_Perf_2026_Aug_Perf_2026.csv
TRUNCATE TABLE staging.statistics_import;
\copy staging.statistics_import FROM 'C:/Users/Spoorthi/MindMetrics/data/raw/MHSDS Time_Series_data_April_2016_Mar_Final_2026_Apr_Aug_26_Perf/MHSDS Time_Series_data_April_2016_Mar_Final_2026_Apr_Aug_26_Perf/MHSDS Time_Series_data_Apr_Perf_2026_Aug_Perf_2026.csv' WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8')
DELETE FROM bronze.time_series WHERE source_file = 'MHSDS Time_Series_data_Apr_Perf_2026_Aug_Perf_2026.csv';
INSERT INTO bronze.time_series SELECT s.*, 'MHSDS Time_Series_data_Apr_Perf_2026_Aug_Perf_2026.csv', NOW() FROM staging.statistics_import s;
SELECT 'MHSDS Time_Series_data_Apr_Perf_2026_Aug_Perf_2026.csv' AS source_file, COUNT(*) AS loaded_rows FROM bronze.time_series WHERE source_file = 'MHSDS Time_Series_data_Apr_Perf_2026_Aug_Perf_2026.csv';
COMMIT;
