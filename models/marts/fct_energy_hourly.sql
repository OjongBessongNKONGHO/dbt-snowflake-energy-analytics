WITH consumption AS (

    SELECT
        recorded_at_utc,
        country_code,
        load_type,
        load_mwh
    FROM {{ ref('stg_energy_consumption') }}
    WHERE load_type = 'actual'

),

generation AS (

    SELECT
        recorded_at_utc,
        country_code,
        energy_source,
        generation_mwh
    FROM {{ ref('stg_energy_generation') }}

),

generation_agg AS (

    SELECT
        recorded_at_utc,
        country_code,
        SUM(generation_mwh) AS total_generation_mwh,
        SUM(CASE
            WHEN energy_source IN ('solar', 'wind_onshore', 'wind_offshore')
            THEN generation_mwh ELSE 0
        END) AS renewable_generation_mwh
    FROM generation
    GROUP BY recorded_at_utc, country_code

),

renewable_share AS (

    SELECT
        recorded_at_utc,
        country_code,
        renewable_share_pct
    FROM {{ ref('int_renewable_share') }}

),

forecast_error AS (

    SELECT
        recorded_at_utc,
        country_code,
        forecast_mwh,
        error_mwh,
        error_pct
    FROM {{ ref('int_forecast_error') }}

)

SELECT
    {{ dbt_utils.generate_surrogate_key(['c.recorded_at_utc', 'c.country_code']) }} AS energy_hourly_key,
    c.recorded_at_utc,
    DATE(c.recorded_at_utc) AS recorded_date,
    c.country_code,
    c.load_mwh AS actual_consumption_mwh,
    fe.forecast_mwh AS forecast_consumption_mwh,
    fe.error_mwh AS forecast_error_mwh,
    fe.error_pct AS forecast_error_pct,
    ga.total_generation_mwh,
    ga.renewable_generation_mwh,
    rs.renewable_share_pct,
    c.load_mwh - ga.total_generation_mwh AS net_import_mwh
FROM consumption AS c
LEFT JOIN generation_agg AS ga
    ON c.recorded_at_utc = ga.recorded_at_utc
    AND c.country_code = ga.country_code
LEFT JOIN renewable_share AS rs
    ON c.recorded_at_utc = rs.recorded_at_utc
    AND c.country_code = rs.country_code
LEFT JOIN forecast_error AS fe
    ON c.recorded_at_utc = fe.recorded_at_utc
    AND c.country_code = fe.country_code