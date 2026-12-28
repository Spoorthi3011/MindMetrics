--
-- PostgreSQL database dump
--

\restrict o88Q2Uah6XN7wZ6EVpxIbTKmUi0BVJbIdA1Tjn7rr8Q4HkiTtyHnsyosUFPxt6x

-- Dumped from database version 19.0
-- Dumped by pg_dump version 19.0

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: bronze; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA bronze;


--
-- Name: gold; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA gold;


--
-- Name: silver; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA silver;


--
-- Name: staging; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA staging;


--
-- Name: safe_date(text); Type: FUNCTION; Schema: silver; Owner: -
--

CREATE FUNCTION silver.safe_date(raw_value text) RETURNS date
    LANGUAGE plpgsql IMMUTABLE
    AS $_$
DECLARE
    clean_value TEXT;
    parsed_date DATE;
BEGIN
    clean_value := BTRIM(raw_value);

    IF clean_value IS NULL
       OR clean_value = '' THEN
        RETURN NULL;
    END IF;

    IF clean_value ~ '^[0-9]{2}/[0-9]{2}/[0-9]{4}$' THEN

        parsed_date := TO_DATE(
            clean_value, 'DD/MM/YYYY'
        );

        IF TO_CHAR(parsed_date, 'DD/MM/YYYY')
           = clean_value THEN
            RETURN parsed_date;
        END IF;

    ELSIF clean_value ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN

        parsed_date := TO_DATE(
            clean_value, 'YYYY-MM-DD'
        );

        IF TO_CHAR(parsed_date, 'YYYY-MM-DD')
           = clean_value THEN
            RETURN parsed_date;
        END IF;

    END IF;

    RETURN NULL;

EXCEPTION
    WHEN data_exception THEN
        RETURN NULL;
END;
$_$;


--
-- Name: safe_numeric(text); Type: FUNCTION; Schema: silver; Owner: -
--

CREATE FUNCTION silver.safe_numeric(raw_value text) RETURNS numeric
    LANGUAGE sql IMMUTABLE
    AS $_$
    SELECT CASE
        WHEN BTRIM(raw_value)
             ~ '^[+-]?[0-9]+(\.[0-9]+)?$'
        THEN BTRIM(raw_value)::NUMERIC
        ELSE NULL
    END;
$_$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: data_coverage; Type: TABLE; Schema: bronze; Owner: -
--

CREATE TABLE bronze.data_coverage (
    reporting_period_start text,
    reporting_period_end text,
    status text,
    organisation_code text,
    organisation_name text,
    table_name text,
    coverage_count text,
    source_file text,
    ingested_at timestamp with time zone DEFAULT now()
);


--
-- Name: monthly_statistics; Type: TABLE; Schema: bronze; Owner: -
--

CREATE TABLE bronze.monthly_statistics (
    reporting_period_start text,
    reporting_period_end text,
    status text,
    breakdown text,
    primary_level text,
    primary_level_description text,
    secondary_level text,
    secondary_level_description text,
    measure_id text,
    measure_name text,
    measure_value text,
    source_file text,
    ingested_at timestamp with time zone DEFAULT now()
);


--
-- Name: time_series; Type: TABLE; Schema: bronze; Owner: -
--

CREATE TABLE bronze.time_series (
    reporting_period_start text,
    reporting_period_end text,
    status text,
    breakdown text,
    primary_level text,
    primary_level_description text,
    secondary_level text,
    secondary_level_description text,
    measure_id text,
    measure_name text,
    measure_value text,
    source_file text,
    ingested_at timestamp with time zone DEFAULT now()
);


--
-- Name: monthly_statistics; Type: TABLE; Schema: silver; Owner: -
--

CREATE TABLE silver.monthly_statistics (
    dataset_type text,
    reporting_period_start date,
    reporting_period_end date,
    raw_start_date text,
    raw_end_date text,
    status text,
    breakdown text,
    primary_level text,
    primary_level_description text,
    secondary_level text,
    secondary_level_description text,
    measure_id text,
    measure_name text,
    measure_value numeric,
    raw_measure_value text,
    source_file text,
    ingested_at timestamp with time zone,
    reporting_days integer,
    value_status text,
    reporting_window text,
    date_quality_status text,
    transformed_at timestamp with time zone
);


--
-- Name: v_national_performance; Type: VIEW; Schema: gold; Owner: -
--

CREATE VIEW gold.v_national_performance AS
 SELECT reporting_period_start,
    reporting_period_end,
    reporting_days,
    status,
    primary_level,
    primary_level_description,
    secondary_level,
    secondary_level_description,
    measure_id,
    measure_name,
    measure_value,
    value_status,
    reporting_window,
    date_quality_status,
    source_file
   FROM silver.monthly_statistics
  WHERE ((breakdown = 'England'::text) AND (date_quality_status = 'valid_range'::text));


--
-- Name: v_core_kpis; Type: VIEW; Schema: gold; Owner: -
--

CREATE VIEW gold.v_core_kpis AS
 SELECT reporting_period_start,
    reporting_period_end,
    status,
    measure_id,
    measure_name,
    measure_value,
    value_status
   FROM gold.v_national_performance
  WHERE ((measure_id = ANY (ARRAY['MHS01'::text, 'MHS23'::text, 'MHS30'::text, 'MHS32'::text, 'AMH01'::text, 'CYP01'::text, 'LDA01'::text, 'EIP23d'::text, 'EIP23e'::text, 'EIP23f'::text, 'PLS121'::text, 'PLS122'::text, 'PLS123'::text])) AND (reporting_window = 'monthly_length'::text));


--
-- Name: v_data_quality; Type: VIEW; Schema: gold; Owner: -
--

CREATE VIEW gold.v_data_quality AS
 SELECT reporting_period_end,
    status,
    breakdown,
    count(*) AS total_records,
    count(*) FILTER (WHERE (value_status = 'available'::text)) AS available_records,
    count(*) FILTER (WHERE (value_status = 'suppressed'::text)) AS suppressed_records,
    count(*) FILTER (WHERE (value_status = 'missing'::text)) AS missing_records,
    count(*) FILTER (WHERE (value_status = 'invalid'::text)) AS invalid_records,
    round(((100.0 * (count(*) FILTER (WHERE (value_status = 'available'::text)))::numeric) / (NULLIF(count(*), 0))::numeric), 2) AS availability_pct,
    round(((100.0 * (count(*) FILTER (WHERE (value_status = 'suppressed'::text)))::numeric) / (NULLIF(count(*), 0))::numeric), 2) AS suppression_pct
   FROM silver.monthly_statistics
  GROUP BY reporting_period_end, status, breakdown;


--
-- Name: v_eip_waiting; Type: VIEW; Schema: gold; Owner: -
--

CREATE VIEW gold.v_eip_waiting AS
 WITH waiting_metrics AS (
         SELECT v_core_kpis.reporting_period_end,
            v_core_kpis.status,
            max(v_core_kpis.measure_value) FILTER (WHERE (v_core_kpis.measure_id = 'EIP23d'::text)) AS total_waiting,
            max(v_core_kpis.measure_value) FILTER (WHERE (v_core_kpis.measure_id = 'EIP23e'::text)) AS within_two_weeks,
            max(v_core_kpis.measure_value) FILTER (WHERE (v_core_kpis.measure_id = 'EIP23f'::text)) AS over_two_weeks
           FROM gold.v_core_kpis
          WHERE ((v_core_kpis.value_status = 'available'::text) AND (v_core_kpis.measure_id = ANY (ARRAY['EIP23d'::text, 'EIP23e'::text, 'EIP23f'::text])))
          GROUP BY v_core_kpis.reporting_period_end, v_core_kpis.status
         HAVING ((count(*) = 3) AND (count(DISTINCT v_core_kpis.measure_id) = 3))
        )
 SELECT reporting_period_end,
    status,
    total_waiting,
    within_two_weeks,
    over_two_weeks,
    round(((100.0 * over_two_weeks) / NULLIF(total_waiting, (0)::numeric)), 2) AS over_two_weeks_pct,
    ((total_waiting - within_two_weeks) - over_two_weeks) AS reconciliation_difference
   FROM waiting_metrics;


--
-- Name: time_series; Type: TABLE; Schema: silver; Owner: -
--

CREATE TABLE silver.time_series (
    dataset_type text,
    reporting_period_start date,
    reporting_period_end date,
    raw_start_date text,
    raw_end_date text,
    status text,
    breakdown text,
    primary_level text,
    primary_level_description text,
    secondary_level text,
    secondary_level_description text,
    measure_id text,
    measure_name text,
    measure_value numeric,
    raw_measure_value text,
    source_file text,
    ingested_at timestamp with time zone,
    reporting_days integer,
    value_status text,
    reporting_window text,
    date_quality_status text,
    transformed_at timestamp with time zone
);


--
-- Name: v_mhs01_history; Type: VIEW; Schema: gold; Owner: -
--

CREATE VIEW gold.v_mhs01_history AS
 WITH prepared AS (
         SELECT time_series.dataset_type,
            time_series.reporting_period_start,
            time_series.reporting_period_end,
            time_series.raw_start_date,
            time_series.raw_end_date,
            time_series.status,
            time_series.breakdown,
            time_series.primary_level,
            time_series.primary_level_description,
            time_series.secondary_level,
            time_series.secondary_level_description,
            time_series.measure_id,
            time_series.measure_name,
            time_series.measure_value,
            time_series.raw_measure_value,
            time_series.source_file,
            time_series.ingested_at,
            time_series.reporting_days,
            time_series.value_status,
            time_series.reporting_window,
            time_series.date_quality_status,
            time_series.transformed_at,
            (date_trunc('month'::text, (time_series.reporting_period_end)::timestamp with time zone))::date AS expected_start
           FROM silver.time_series
          WHERE ((time_series.measure_id = 'MHS01'::text) AND (time_series.breakdown = 'England'::text))
        ), corrected AS (
         SELECT prepared.dataset_type,
            prepared.reporting_period_start,
            prepared.reporting_period_end,
            prepared.raw_start_date,
            prepared.raw_end_date,
            prepared.status,
            prepared.breakdown,
            prepared.primary_level,
            prepared.primary_level_description,
            prepared.secondary_level,
            prepared.secondary_level_description,
            prepared.measure_id,
            prepared.measure_name,
            prepared.measure_value,
            prepared.raw_measure_value,
            prepared.source_file,
            prepared.ingested_at,
            prepared.reporting_days,
            prepared.value_status,
            prepared.reporting_window,
            prepared.date_quality_status,
            prepared.transformed_at,
            prepared.expected_start,
                CASE
                    WHEN ((prepared.source_file = 'MHSDS Time_Series_data_Apr_25_Mar_2026_Final.csv'::text) AND (prepared.reporting_period_end >= '2025-04-01'::date) AND (prepared.reporting_period_end <= '2026-03-31'::date) AND (prepared.reporting_period_start <> prepared.expected_start) AND (prepared.raw_start_date = to_char((prepared.expected_start)::timestamp with time zone, 'MM/DD/YYYY'::text)) AND (prepared.reporting_period_end = (((prepared.expected_start + '1 mon'::interval) - '1 day'::interval))::date)) THEN prepared.expected_start
                    ELSE prepared.reporting_period_start
                END AS corrected_start
           FROM prepared
        )
 SELECT raw_start_date,
    reporting_period_start AS original_start,
    corrected_start AS reporting_period_start,
    reporting_period_end,
    ((reporting_period_end - corrected_start) + 1) AS reporting_days,
    status,
    measure_id,
    measure_name,
    measure_value,
    value_status,
    source_file,
        CASE
            WHEN (corrected_start <> reporting_period_start) THEN 'inferred_date_format_correction'::text
            ELSE 'unchanged'::text
        END AS correction_status
   FROM corrected;


--
-- Name: v_forecasting_dataset; Type: VIEW; Schema: gold; Owner: -
--

CREATE VIEW gold.v_forecasting_dataset AS
 SELECT reporting_period_start,
    reporting_period_end,
    measure_id,
    measure_name,
    measure_value,
    status,
    correction_status
   FROM gold.v_mhs01_history
  WHERE ((value_status = 'available'::text) AND (reporting_period_start = (date_trunc('month'::text, (reporting_period_end)::timestamp with time zone))::date) AND (reporting_period_end = (((date_trunc('month'::text, (reporting_period_end)::timestamp with time zone) + '1 mon'::interval) - '1 day'::interval))::date));


--
-- Name: data_coverage; Type: TABLE; Schema: silver; Owner: -
--

CREATE TABLE silver.data_coverage (
    reporting_period_start date,
    reporting_period_end date,
    raw_start_date text,
    raw_end_date text,
    status text,
    organisation_code text,
    organisation_name text,
    table_name text,
    coverage_count numeric,
    raw_coverage_count text,
    value_status text,
    source_file text,
    ingested_at timestamp with time zone,
    transformed_at timestamp with time zone
);


--
-- Name: v_statistics_transformed; Type: VIEW; Schema: silver; Owner: -
--

CREATE VIEW silver.v_statistics_transformed AS
 WITH raw_data AS (
         SELECT 'monthly'::text AS dataset_type,
            m.reporting_period_start,
            m.reporting_period_end,
            m.status,
            m.breakdown,
            m.primary_level,
            m.primary_level_description,
            m.secondary_level,
            m.secondary_level_description,
            m.measure_id,
            m.measure_name,
            m.measure_value,
            m.source_file,
            m.ingested_at
           FROM bronze.monthly_statistics m
        UNION ALL
         SELECT 'historical'::text AS dataset_type,
            t.reporting_period_start,
            t.reporting_period_end,
            t.status,
            t.breakdown,
            t.primary_level,
            t.primary_level_description,
            t.secondary_level,
            t.secondary_level_description,
            t.measure_id,
            t.measure_name,
            t.measure_value,
            t.source_file,
            t.ingested_at
           FROM bronze.time_series t
        ), typed_data AS (
         SELECT raw_data.dataset_type,
            silver.safe_date(raw_data.reporting_period_start) AS reporting_period_start,
            silver.safe_date(raw_data.reporting_period_end) AS reporting_period_end,
            raw_data.reporting_period_start AS raw_start_date,
            raw_data.reporting_period_end AS raw_end_date,
            btrim(raw_data.status) AS status,
            btrim(raw_data.breakdown) AS breakdown,
            btrim(raw_data.primary_level) AS primary_level,
            btrim(raw_data.primary_level_description) AS primary_level_description,
            btrim(raw_data.secondary_level) AS secondary_level,
            btrim(raw_data.secondary_level_description) AS secondary_level_description,
            btrim(raw_data.measure_id) AS measure_id,
            btrim(raw_data.measure_name) AS measure_name,
            silver.safe_numeric(raw_data.measure_value) AS measure_value,
            raw_data.measure_value AS raw_measure_value,
            raw_data.source_file,
            raw_data.ingested_at
           FROM raw_data
        ), enriched_data AS (
         SELECT typed_data.dataset_type,
            typed_data.reporting_period_start,
            typed_data.reporting_period_end,
            typed_data.raw_start_date,
            typed_data.raw_end_date,
            typed_data.status,
            typed_data.breakdown,
            typed_data.primary_level,
            typed_data.primary_level_description,
            typed_data.secondary_level,
            typed_data.secondary_level_description,
            typed_data.measure_id,
            typed_data.measure_name,
            typed_data.measure_value,
            typed_data.raw_measure_value,
            typed_data.source_file,
            typed_data.ingested_at,
            ((typed_data.reporting_period_end - typed_data.reporting_period_start) + 1) AS reporting_days
           FROM typed_data
        )
 SELECT dataset_type,
    reporting_period_start,
    reporting_period_end,
    raw_start_date,
    raw_end_date,
    status,
    breakdown,
    primary_level,
    primary_level_description,
    secondary_level,
    secondary_level_description,
    measure_id,
    measure_name,
    measure_value,
    raw_measure_value,
    source_file,
    ingested_at,
    reporting_days,
        CASE
            WHEN ((raw_measure_value IS NULL) OR (btrim(raw_measure_value) = ''::text)) THEN 'missing'::text
            WHEN (btrim(raw_measure_value) = '*'::text) THEN 'suppressed'::text
            WHEN (measure_value IS NULL) THEN 'invalid'::text
            ELSE 'available'::text
        END AS value_status,
        CASE
            WHEN ((reporting_days >= 28) AND (reporting_days <= 31)) THEN 'monthly_length'::text
            WHEN ((reporting_days >= 89) AND (reporting_days <= 92)) THEN 'quarterly_length'::text
            WHEN ((reporting_days >= 365) AND (reporting_days <= 366)) THEN 'annual_length'::text
            ELSE 'other'::text
        END AS reporting_window,
        CASE
            WHEN ((reporting_period_start IS NULL) OR (reporting_period_end IS NULL)) THEN 'invalid_date'::text
            WHEN (reporting_days <= 0) THEN 'invalid_range'::text
            WHEN (reporting_days > 366) THEN 'review_required'::text
            ELSE 'valid_range'::text
        END AS date_quality_status,
    now() AS transformed_at
   FROM enriched_data;


--
-- Name: coverage_import; Type: TABLE; Schema: staging; Owner: -
--

CREATE TABLE staging.coverage_import (
    reporting_period_start text,
    reporting_period_end text,
    status text,
    organisation_code text,
    organisation_name text,
    table_name text,
    coverage_count text
);


--
-- Name: statistics_import; Type: TABLE; Schema: staging; Owner: -
--

CREATE TABLE staging.statistics_import (
    reporting_period_start text,
    reporting_period_end text,
    status text,
    breakdown text,
    primary_level text,
    primary_level_description text,
    secondary_level text,
    secondary_level_description text,
    measure_id text,
    measure_name text,
    measure_value text
);


--
-- Name: idx_coverage_organisation; Type: INDEX; Schema: silver; Owner: -
--

CREATE INDEX idx_coverage_organisation ON silver.data_coverage USING btree (organisation_code, reporting_period_end);


--
-- Name: idx_historical_measure_period; Type: INDEX; Schema: silver; Owner: -
--

CREATE INDEX idx_historical_measure_period ON silver.time_series USING btree (measure_id, breakdown, reporting_period_end);


--
-- Name: idx_monthly_measure_period; Type: INDEX; Schema: silver; Owner: -
--

CREATE INDEX idx_monthly_measure_period ON silver.monthly_statistics USING btree (measure_id, breakdown, reporting_period_end);


--
-- PostgreSQL database dump complete
--

\unrestrict o88Q2Uah6XN7wZ6EVpxIbTKmUi0BVJbIdA1Tjn7rr8Q4HkiTtyHnsyosUFPxt6x

