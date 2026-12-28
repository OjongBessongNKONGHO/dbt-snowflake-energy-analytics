{{ config(materialized='view') }}

{#
    Unpivot wide-format renewable generation columns into a normalized long table.
    One row per (timestamp, country, energy_source).

    Column naming convention in source:
        {COUNTRY_CODE}_{source}_generation_actual
    where source is one of: solar, wind_onshore, wind_offshore
#}

{%- set entries = [
    ('AT', 'solar'),
    ('AT', 'wind_onshore'),
    ('BE', 'solar'),
    ('BE', 'wind_onshore'),
    ('BE', 'wind_offshore'),
    ('CZ', 'solar'),
    ('CZ', 'wind_onshore'),
    ('DE', 'solar'),
    ('DE', 'wind_onshore'),
    ('DE', 'wind_offshore'),
    ('DK', 'solar'),
    ('DK', 'wind_onshore'),
    ('DK', 'wind_offshore'),
    ('ES', 'solar'),
    ('ES', 'wind_onshore'),
    ('FR', 'solar'),
    ('FR', 'wind_onshore'),
    ('GB_GBN', 'solar'),
    ('GB_GBN', 'wind_onshore'),
    ('GB_GBN', 'wind_offshore'),
    ('IT', 'solar'),
    ('IT', 'wind_onshore'),
    ('NL', 'solar'),
    ('NL', 'wind_onshore'),
    ('NL', 'wind_offshore'),
    ('PL', 'solar'),
    ('PL', 'wind_onshore'),
    ('PT', 'solar'),
    ('PT', 'wind_onshore'),
    ('PT', 'wind_offshore'),
    ('SE', 'wind_onshore'),
] -%}

{% for country_code, src in entries %}
select
    "utc_timestamp"::timestamp_ntz         as recorded_at_utc,
    try_to_timestamp_tz("cet_cest_timestamp") as recorded_at_local,
    '{{ country_code }}'                   as country_code,
    '{{ src }}'                            as energy_source,
    "{{ country_code }}_{{ src }}_generation_actual"::float as generation_mwh
from {{ source('raw', 'raw_opsd_energy') }}
where "{{ country_code }}_{{ src }}_generation_actual" is not null
{% if not loop.last %}
union all
{% endif %}
{% endfor %}
