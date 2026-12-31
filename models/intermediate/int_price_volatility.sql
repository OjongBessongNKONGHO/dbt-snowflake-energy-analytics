WITH prices AS (

    SELECT
        recorded_at_utc,
        bidding_zone,
        zone_name,
        price_eur_per_mwh
    FROM {{ ref('stg_energy_prices') }}
    WHERE price_eur_per_mwh IS NOT NULL

)

SELECT
    DATE(recorded_at_utc) AS price_date,
    bidding_zone,
    zone_name,
    COUNT(*) AS hours_with_price,
    ROUND(AVG(price_eur_per_mwh), 2) AS avg_price_eur,
    ROUND(MIN(price_eur_per_mwh), 2) AS min_price_eur,
    ROUND(MAX(price_eur_per_mwh), 2) AS max_price_eur,
    ROUND(MAX(price_eur_per_mwh) - MIN(price_eur_per_mwh), 2) AS price_spread_eur,
    ROUND(STDDEV(price_eur_per_mwh), 2) AS price_stddev_eur
FROM prices
GROUP BY DATE(recorded_at_utc), bidding_zone, zone_name