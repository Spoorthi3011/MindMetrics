CREATE OR REPLACE VIEW gold.v_health_inequalities AS

SELECT
    reporting_period_start,
    reporting_period_end,
    reporting_days,
    reporting_window,
    status,
    measure_id,
    measure_name,
    measure_value,
    value_status,
    breakdown,
    primary_level,
    primary_level_description,

    CASE
        WHEN breakdown = 'England'
            THEN 'National'
        WHEN breakdown = 'England; Age Band'
            THEN 'Age'
        WHEN breakdown = 'England; Gender'
            THEN 'Gender'
        WHEN breakdown = 'England; Upper Ethnicity'
            THEN 'Ethnicity'
        WHEN breakdown = 'England; IMD Decile'
            THEN 'Deprivation'
    END AS dimension_name,

    CASE
        WHEN breakdown = 'England'
            THEN 'England'
        WHEN breakdown = 'England; Gender'
            THEN COALESCE(
                NULLIF(primary_level_description, 'NONE'),
                primary_level
            )
        ELSE primary_level
    END AS demographic_group,

    CASE
        WHEN measure_id IN ('MHS81', 'MHS81a')
            THEN 'Detentions'
        WHEN measure_id IN ('MHS84', 'MHS84a')
            THEN 'Community Treatment Orders'
    END AS metric_category,

    CASE
        WHEN measure_id IN ('MHS81', 'MHS84')
            THEN 'Count'
        WHEN measure_id IN ('MHS81a', 'MHS84a')
            THEN 'Rate per 100,000'
    END AS metric_type,

    CASE
        WHEN breakdown = 'England; Age Band'
            AND primary_level = 'Under 18'
            THEN 1
        WHEN breakdown = 'England; Age Band'
            AND primary_level ~ '^[0-9]+'
            THEN SUBSTRING(
                primary_level FROM '^[0-9]+'
            )::INTEGER
        WHEN breakdown = 'England; IMD Decile'
            AND primary_level ~ '^[0-9]+'
            THEN SUBSTRING(
                primary_level FROM '^[0-9]+'
            )::INTEGER
        ELSE 999
    END AS demographic_sort,

    CASE
        WHEN UPPER(TRIM(primary_level)) IN (
            'UNKNOWN',
            'NOT KNOWN',
            'NOT STATED'
        )
        THEN 1
        ELSE 0
    END AS unknown_flag

FROM silver.monthly_statistics

WHERE measure_id IN (
    'MHS81',
    'MHS81a',
    'MHS84',
    'MHS84a'
)

AND breakdown IN (
    'England',
    'England; Age Band',
    'England; Gender',
    'England; Upper Ethnicity',
    'England; IMD Decile'
)

AND reporting_window = 'monthly_length'
AND date_quality_status = 'valid_range';
