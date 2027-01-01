WITH zones AS (

    SELECT DISTINCT
        bidding_zone,
        zone_name
    FROM {{ ref('stg_energy_prices') }}

),

zone_mapping AS (

    SELECT
        bidding_zone,
        zone_name,
        CASE
            WHEN bidding_zone = 'DE_LU' THEN 'DE'
            WHEN bidding_zone LIKE 'NO_%' THEN 'NO'
            WHEN bidding_zone LIKE 'DK_%' THEN 'DK'
            WHEN bidding_zone LIKE 'SE_%' THEN 'SE'
            WHEN bidding_zone LIKE 'IT_%' THEN 'IT'
            WHEN bidding_zone LIKE 'IE_%' THEN 'IE'
            ELSE bidding_zone
        END AS country_code,
        CASE
            WHEN bidding_zone LIKE '%_%' THEN TRUE
            ELSE FALSE
        END AS is_sub_national_zone
    FROM zones

)

SELECT
    {{ dbt_utils.generate_surrogate_key(['bidding_zone']) }} AS bidding_zone_key,
    bidding_zone,
    zone_name,
    country_code,
    is_sub_national_zone
FROM zone_mapping