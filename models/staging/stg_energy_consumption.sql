{{ config(materialized='view') }}

{#
    Unpivot wide-format electricity load (consumption) columns
    into a normalized long table.
    One row per (timestamp, country, load_type).

    Column naming convention in source:
        {COUNTRY_CODE}_load_actual_entsoe_transparency
        {COUNTRY_CODE}_load_forecast_entsoe_transparency
#}

{%- set countries = [
    'AT', 'BE', 'BG', 'CH', 'CY', 'CZ',
    'DE', 'DK', 'EE', 'ES', 'FI', 'FR',
    'GB_GBN', 'GR', 'HR', 'HU', 'IE', 'IT',
    'LT', 'LU', 'LV', 'ME', 'NL', 'NO',
    'PL', 'PT', 'RO', 'RS', 'SE', 'SI', 'SK',
] -%}

{%- set load_types = [
    ('actual',   'load_actual_entsoe_transparency'),
    ('forecast', 'load_forecast_entsoe_transparency'),
] -%}

{# Flatten into a single list to manage union all cleanly #}
{%- set all_entries = [] -%}
{%- for cc in countries -%}
    {%- for label, col_suffix in load_types -%}
        {%- do all_entries.append((cc, label, col_suffix)) -%}
    {%- endfor -%}
{%- endfor -%}

{% for cc, label, col_suffix in all_entries %}
select
    "utc_timestamp"::timestamp_ntz         as recorded_at_utc,
    try_to_timestamp_tz("cet_cest_timestamp") as recorded_at_local,
    '{{ cc }}'                             as country_code,
    '{{ label }}'                          as load_type,
    "{{ cc }}_{{ col_suffix }}"::float as load_mwh
from {{ source('raw', 'raw_opsd_energy') }}
where "{{ cc }}_{{ col_suffix }}" is not null
{% if not loop.last %}
union all
{% endif %}
{% endfor %}
