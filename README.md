# European Energy Analytics Pipeline

[![dbt](https://img.shields.io/badge/dbt-1.12-FF694B?logo=dbt&logoColor=white)](https://www.getdbt.com/)
[![Snowflake](https://img.shields.io/badge/Snowflake-29B5E8?logo=snowflake&logoColor=white)](https://www.snowflake.com/)
[![Python](https://img.shields.io/badge/Python-3.12-3776AB?logo=python&logoColor=white)](https://www.python.org/)
[![Tests](https://img.shields.io/badge/tests-55%20passing-brightgreen)]()
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

A production-grade analytics engineering pipeline that transforms raw European electricity market data into clean, tested, analytics-ready models. Built with **dbt Core** and **Snowflake**, following the dimensional modeling patterns described in Kimball's methodology.

---

## Why This Project

European electricity markets generate massive volumes of time-series data across countries, bidding zones, and energy sources. This pipeline solves three problems:

1. **Structural complexity**: The raw OPSD dataset stores 300+ metrics as wide-format columns (one column per country per metric). This pipeline unpivots them into normalized, queryable tables using Jinja-templated SQL.

2. **Market geography mismatches**: Electricity prices are set by *bidding zone*, not country. Norway alone has 5 zones; Germany and Luxembourg share one. The pipeline preserves this distinction instead of forcing everything into country-level aggregation.

3. **Forecast vs. actuals**: Consumption data includes both real-time measurements and day-ahead forecasts. Keeping them separated enables forecast accuracy analysis -- a key metric for energy trading desks and grid operators.

---

## Pipeline Architecture

```text
                    +-----------------------------+
                    |   OPSD Time Series (CSV)     |
                    |   50,401 rows x 300+ cols    |
                    +-------------+---------------+
                                  |
                        Python ingestion script
                     (snowflake-connector-python)
                                  |
                                  v
             +----------------------------------------+
             |        Snowflake: RAW schema            |
             |   raw_opsd_energy (wide format)         |
             +------------------+---------------------+
                                |
                         dbt staging layer
                   (unpivot, normalize, rename)
                                |
               +----------------+----------------+
               v                v                v
    +--------------+  +--------------+  +--------------+
    | stg_energy   |  | stg_energy   |  | stg_energy   |
    | _consumption |  | _generation  |  | _prices      |
    |              |  |              |  |              |
    | 31 countries |  | 14 countries |  | 21 bidding   |
    | actual +     |  | solar, wind  |  | zones        |
    | forecast     |  | on/offshore  |  | EUR/MWh      |
    +------+-------+  +------+-------+  +------+-------+
           |                 |                 |
           +-----------------+-----------------+
                             |
                   dbt intermediate layer
             (joins, calculations, business logic)
                             |
                             v
             +------------------------------+
             |       dbt marts layer         |
             |  Fact + dimension tables       |
             |  Ready for BI / dashboards     |
             +------------------------------+
```

---

## Tech Stack

| Layer | Tool | Why |
|-------|------|-----|
| **Warehouse** | Snowflake | Columnar storage, automatic scaling, native semi-structured data support |
| **Transformation** | dbt Core 1.12 | Version-controlled SQL, built-in testing, DAG-based execution |
| **Ingestion** | Python 3.12 | Bulk loading via `snowflake-connector-python` with `write_pandas()` |
| **SQL Quality** | SQLFluff | Automated linting with Snowflake dialect rules |
| **Data Source** | [OPSD](https://open-power-system-data.org/) | Open Power System Data -- hourly time series for 37 European countries |

---

## Data Model

### Staging Layer (implemented)

Three normalized models, each built from Jinja-templated unpivoting of the wide-format source:

| Model | Grain | Rows | Key Columns |
|-------|-------|------|-------------|
| `stg_energy_consumption` | 1 row per hour per country per load type | ~3.1M | `recorded_at_utc`, `country_code`, `load_type`, `load_mwh` |
| `stg_energy_generation` | 1 row per hour per country per energy source | ~1.3M | `recorded_at_utc`, `country_code`, `energy_source`, `generation_mwh` |
| `stg_energy_prices` | 1 row per hour per bidding zone | ~1.1M | `recorded_at_utc`, `bidding_zone`, `zone_name`, `price_eur_per_mwh` |

### Intermediate Layer (in progress)

Business logic models that calculate derived metrics:

- Renewable share of total generation per country per hour
- Forecast error (actual load minus forecasted load)
- Price volatility by bidding zone
- Cross-country generation mix comparisons

### Mart Layer (planned)

Dimensional models optimized for BI consumption:

- `fct_energy_hourly` -- consolidated hourly fact table
- `dim_country` -- country attributes and metadata
- `dim_bidding_zone` -- zone-to-country mapping
- `dim_date` -- date dimension with European holidays

---

## Data Quality

**16 schema tests** enforce data integrity at the staging layer:

| Test Type | Count | What It Validates |
|-----------|-------|-------------------|
| `not_null` | 11 | No missing values in key columns |
| `accepted_values` | 3 | Enum fields match expected values (e.g., load_type must be 'actual' or 'forecast') |
| `relationships` | 1 | Every country in generation data exists in consumption data |
| `unique` | 1 | No duplicate records at the grain level |

Source freshness is monitored with automated thresholds:
- **Warn** after 365 days without new data
- **Error** after 730 days

---

## Screenshots

### Snowflake Schema Structure
The pipeline creates two schemas: `RAW` for the ingested source table and `RAW_STAGING` for the three dbt-managed views.

![Snowflake schema tree](docs/images/snowflake-schema-tree.png)

### Raw Source Table (300+ Columns)
The raw OPSD dataset loaded as a single wide-format table -- this is the problem the staging layer solves.

![Raw wide table](docs/images/snowflake-raw-wide-table.png)

### Staging Query Results
Clean, normalized output from `stg_energy_consumption` after Jinja-templated unpivoting.

![Staging query results](docs/images/snowflake-staging-query.png)

### dbt run -- Staging Models
All three staging views created successfully in Snowflake.

![dbt run staging](docs/images/dbt-run-staging.png)

### dbt test -- 16/16 Passing
Full test suite validating data integrity across all staging models.

![dbt test staging pass](docs/images/dbt-test-staging-pass.png)

---

## Project Structure

```text
dbt-snowflake-energy-analytics/
|
+-- ingestion/
|   +-- load_to_snowflake.py          # Bulk CSV loader with write_pandas()
|   +-- opsd_time_series_60min.csv    # 50,401-row source dataset
|
+-- models/
|   +-- staging/
|   |   +-- _sources.yml              # Source definitions + freshness checks
|   |   +-- staging.yml               # Column descriptions + 16 schema tests
|   |   +-- stg_energy_consumption.sql
|   |   +-- stg_energy_generation.sql
|   |   +-- stg_energy_prices.sql
|   +-- intermediate/                 # Business logic joins (in progress)
|   +-- marts/                        # Fact + dimension tables (planned)
|
+-- docs/images/                      # Pipeline screenshots and visuals
+-- tests/                            # Custom singular tests
+-- .sqlfluff                         # SQL linting configuration
+-- packages.yml                      # dbt package dependencies
+-- dbt_project.yml                   # Project configuration
```

---

## Design Decisions

| Decision | Rationale |
|----------|-----------|
| **Jinja loops for unpivoting** | The raw table has 300+ columns. Writing 31 x 2 = 62 manual UNION ALL blocks for consumption alone would be unmaintainable. A `{% for %}` loop generates them from a list of country codes, keeping the SQL DRY and extensible. |
| **Bidding zones as first-class entities** | Joining prices to countries via a simple country code would silently lose data. DE_LU, the combined Germany-Luxembourg zone, has no single country code. Norway's 5 zones have 5 different prices at any given hour. The model respects market reality. |
| **Separate load types in staging** | Combining actual and forecast into one `load_mwh` column with a flag is intentional. Downstream intermediate models can pivot them side-by-side for error analysis without self-joins. |
| **Source freshness on a static dataset** | Even though the CSV won't update, configuring freshness checks demonstrates production readiness. In a real pipeline, this would catch stale data from an API source. |

---

## Running Locally

```bash
# Prerequisites: Python 3.10+, dbt-snowflake, a Snowflake account

# 1. Clone
git clone https://github.com/OjongBessongNKONGHO/dbt-snowflake-energy-analytics.git
cd dbt-snowflake-energy-analytics

# 2. Configure Snowflake credentials in ~/.dbt/profiles.yml

# 3. Install dbt packages
dbt deps

# 4. Load raw data into Snowflake
python ingestion/load_to_snowflake.py

# 5. Build all models
dbt run

# 6. Run all tests
dbt test

# 7. Generate and serve documentation
dbt docs generate
dbt docs serve
```

---

## Roadmap

- [x] Raw data ingestion to Snowflake
- [x] Staging models with Jinja-templated unpivoting
- [x] 16 schema tests (not_null, accepted_values, relationships)
- [x] Source freshness monitoring
- [ ] Intermediate models (renewable share, forecast error, price volatility)
- [ ] Mart layer (fact + dimension tables)
- [ ] dbt documentation site (`dbt docs generate`)
- [ ] CI/CD with GitHub Actions
- [ ] Pre-commit hooks with SQLFluff
- [ ] Snowflake role-based access control (RBAC)

---

## Author

**Ojong Bessong NKONGHO**
BSc Computer Science and Engineering | Pre-admitted MSc Data Engineering for AI