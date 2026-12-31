WITH consumption AS (

    SELECT
        recorded_at_utc,
        country_code,
        load_type,
        load_mwh
    FROM {{ ref('stg_energy_consumption') }}

),

actual AS (

    SELECT
        recorded_at_utc,
        country_code,
        load_mwh AS actual_mwh
    FROM consumption
    WHERE load_type = 'actual'

),

forecast AS (

    SELECT
        recorded_at_utc,
        country_code,
        load_mwh AS forecast_mwh
    FROM consumption
    WHERE load_type = 'forecast'

)

SELECT
    a.recorded_at_utc,
    a.country_code,
    a.actual_mwh,
    f.forecast_mwh,
    a.actual_mwh - f.forecast_mwh AS error_mwh,
    CASE
        WHEN f.forecast_mwh > 0
            THEN ROUND((a.actual_mwh - f.forecast_mwh) / f.forecast_mwh * 100, 2)
        ELSE NULL
    END AS error_pct
FROM actual AS a
INNER JOIN forecast AS f
    ON a.recorded_at_utc = f.recorded_at_utc
    AND a.country_code = f.country_code