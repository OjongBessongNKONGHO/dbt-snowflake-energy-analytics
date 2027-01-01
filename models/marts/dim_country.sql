WITH countries AS (

    SELECT DISTINCT
        country_code
    FROM {{ ref('stg_energy_consumption') }}

),

country_names AS (

    SELECT
        country_code,
        CASE country_code
            WHEN 'AT' THEN 'Austria'
            WHEN 'BE' THEN 'Belgium'
            WHEN 'BG' THEN 'Bulgaria'
            WHEN 'CH' THEN 'Switzerland'
            WHEN 'CY' THEN 'Cyprus'
            WHEN 'CZ' THEN 'Czech Republic'
            WHEN 'DE' THEN 'Germany'
            WHEN 'DK' THEN 'Denmark'
            WHEN 'EE' THEN 'Estonia'
            WHEN 'ES' THEN 'Spain'
            WHEN 'FI' THEN 'Finland'
            WHEN 'FR' THEN 'France'
            WHEN 'GB' THEN 'United Kingdom'
            WHEN 'GR' THEN 'Greece'
            WHEN 'HR' THEN 'Croatia'
            WHEN 'HU' THEN 'Hungary'
            WHEN 'IE' THEN 'Ireland'
            WHEN 'IT' THEN 'Italy'
            WHEN 'LT' THEN 'Lithuania'
            WHEN 'LU' THEN 'Luxembourg'
            WHEN 'LV' THEN 'Latvia'
            WHEN 'ME' THEN 'Montenegro'
            WHEN 'MK' THEN 'North Macedonia'
            WHEN 'NL' THEN 'Netherlands'
            WHEN 'NO' THEN 'Norway'
            WHEN 'PL' THEN 'Poland'
            WHEN 'PT' THEN 'Portugal'
            WHEN 'RO' THEN 'Romania'
            WHEN 'RS' THEN 'Serbia'
            WHEN 'SE' THEN 'Sweden'
            WHEN 'SI' THEN 'Slovenia'
            WHEN 'SK' THEN 'Slovakia'
            ELSE country_code
        END AS country_name
    FROM countries

)

SELECT
    {{ dbt_utils.generate_surrogate_key(['country_code']) }} AS country_key,
    country_code,
    country_name
FROM country_names