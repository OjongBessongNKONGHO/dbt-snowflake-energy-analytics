{{ config(materialized='view') }}

{#
    Unpivot day-ahead electricity price columns into a normalized long table.
    One row per (timestamp, bidding_zone).

    Prices are reported per bidding zone, not always per country.
    Examples: DE_LU (Germany-Luxembourg), DK_1 / DK_2 (Danish zones),
    NO_1..NO_5 (Norwegian zones), SE_1..SE_4 (Swedish zones).

    Column naming convention in source:
        {ZONE}_price_day_ahead
#}

{%- set zones = [
    ('AT',       'Austria'),
    ('DE_LU',    'Germany-Luxembourg'),
    ('DK_1',     'Denmark West'),
    ('DK_2',     'Denmark East'),
    ('GB_GBN',   'Great Britain'),
    ('IE_sem',   'Ireland SEM'),
    ('IT_NORD',  'Italy North'),
    ('IT_CNOR',  'Italy Central North'),
    ('IT_CSUD',  'Italy Central South'),
    ('IT_SUD',   'Italy South'),
    ('IT_SARD',  'Italy Sardinia'),
    ('IT_SICI',  'Italy Sicily'),
    ('NO_1',     'Norway Oslo'),
    ('NO_2',     'Norway Kristiansand'),
    ('NO_3',     'Norway Trondheim'),
    ('NO_4',     'Norway Tromsoe'),
    ('NO_5',     'Norway Bergen'),
    ('SE_1',     'Sweden Luleaa'),
    ('SE_2',     'Sweden Sundsvall'),
    ('SE_3',     'Sweden Stockholm'),
    ('SE_4',     'Sweden Malmoe'),
] -%}

{% for zone_code, zone_name in zones %}
select
    "utc_timestamp"::timestamp_ntz         as recorded_at_utc,
    try_to_timestamp_tz("cet_cest_timestamp") as recorded_at_local,
    '{{ zone_code }}'                      as bidding_zone,
    '{{ zone_name }}'                      as zone_name,
    "{{ zone_code }}_price_day_ahead"::float as price_eur_per_mwh
from {{ source('raw', 'raw_opsd_energy') }}
where "{{ zone_code }}_price_day_ahead" is not null
{% if not loop.last %}
union all
{% endif %}
{% endfor %}
