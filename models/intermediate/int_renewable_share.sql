WITH generation AS (

    SELECT
        recorded_at_utc,
        country_code,
        energy_source,
        generation_mwh
    FROM {{ ref('stg_energy_generation') }}

),

renewable AS (

    SELECT
        recorded_at_utc,
        country_code,
        SUM(generation_mwh) AS renewable_mwh
    FROM generation
    WHERE energy_source IN ('solar', 'wind_onshore', 'wind_offshore')
    GROUP BY recorded_at_utc, country_code

),

total AS (

    SELECT
        recorded_at_utc,
        country_code,
        SUM(generation_mwh) AS total_mwh
    FROM generation
    GROUP BY recorded_at_utc, country_code

)

SELECT
    t.recorded_at_utc,
    t.country_code,
    COALESCE(r.renewable_mwh, 0) AS renewable_mwh,
    t.total_mwh,
    CASE
        WHEN t.total_mwh > 0
            THEN ROUND(COALESCE(r.renewable_mwh, 0) / t.total_mwh * 100, 2)
        ELSE 0
    END AS renewable_share_pct
FROM total AS t
LEFT JOIN renewable AS r
    ON t.recorded_at_utc = r.recorded_at_utc
    AND t.country_code = r.country_code