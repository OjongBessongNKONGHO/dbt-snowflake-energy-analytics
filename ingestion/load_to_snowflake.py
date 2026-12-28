"""
Load OPSD time series CSV into Snowflake RAW schema.

Uses Snowflake internal stage + INFER_SCHEMA to auto-detect all 290+ columns,
then COPY INTO with MATCH_BY_COLUMN_NAME for robust loading.

Usage:
    pip install snowflake-connector-python
    python load_to_snowflake.py
"""

import snowflake.connector
import os
import sys


def main():
    csv_path = os.path.join(
        os.path.dirname(os.path.abspath(__file__)),
        "opsd_time_series_60min.csv",
    )

    if not os.path.exists(csv_path):
        print(f"ERROR: CSV not found at {csv_path}")
        sys.exit(1)

    file_size_mb = os.path.getsize(csv_path) / (1024 * 1024)
    print(f"Found CSV: {file_size_mb:.1f} MB")

    # -- connect --------------------------------------------------------
    import getpass
    pwd = getpass.getpass("Snowflake password: ")
    print("Connecting to Snowflake...")
    conn = snowflake.connector.connect(
        account="SRFNLMD-UL19261",
        user="OJONGNKONGHO",
        password=pwd,
        database="ENERGY_ANALYTICS",
        schema="RAW",
        warehouse="TRANSFORM_WH",
        role="ACCOUNTADMIN",
    )
    cur = conn.cursor()
    print("Connected.")

    try:
        # -- file format ------------------------------------------------
        print("Creating file format...")
        cur.execute("""
            CREATE OR REPLACE FILE FORMAT raw_csv_format
                TYPE            = 'CSV'
                FIELD_DELIMITER = ','
                PARSE_HEADER    = TRUE
                FIELD_OPTIONALLY_ENCLOSED_BY = '"'
                NULL_IF         = ('')
                TRIM_SPACE      = TRUE
                ERROR_ON_COLUMN_COUNT_MISMATCH = FALSE;
        """)

        # -- internal stage ---------------------------------------------
        print("Creating internal stage...")
        cur.execute("""
            CREATE OR REPLACE STAGE raw_energy_stage
                FILE_FORMAT = raw_csv_format;
        """)

        # -- PUT file to stage ------------------------------------------
        # Snowflake PUT needs forward slashes even on Windows
        put_path = csv_path.replace("\\", "/")
        print(f"Uploading CSV to stage (this may take a minute)...")
        cur.execute(
            f"PUT 'file://{put_path}' @raw_energy_stage "
            f"AUTO_COMPRESS=TRUE OVERWRITE=TRUE;"
        )
        put_result = cur.fetchone()
        print(f"  Upload status: {put_result[6]}")  # status column

        # -- infer schema and create table ------------------------------
        print("Inferring schema from CSV headers (290+ columns)...")
        cur.execute("""
            CREATE OR REPLACE TABLE raw_opsd_energy
                USING TEMPLATE (
                    SELECT ARRAY_AGG(OBJECT_CONSTRUCT(*))
                    FROM TABLE(
                        INFER_SCHEMA(
                            LOCATION   => '@raw_energy_stage',
                            FILE_FORMAT => 'raw_csv_format'
                        )
                    )
                );
        """)
        print("Table created with inferred schema.")

        # -- load data --------------------------------------------------
        print("Loading data with COPY INTO...")
        cur.execute("""
            COPY INTO raw_opsd_energy
                FROM @raw_energy_stage
                FILE_FORMAT      = raw_csv_format
                MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
                ON_ERROR         = 'CONTINUE';
        """)
        copy_result = cur.fetchone()
        rows_loaded = copy_result[3] if copy_result[3] else 0
        errors = copy_result[5] if len(copy_result) > 5 else 0
        print(f"  Rows loaded: {rows_loaded}")
        print(f"  Errors:      {errors}")

        # -- verify -----------------------------------------------------
        cur.execute("SELECT COUNT(*) FROM raw_opsd_energy;")
        total = cur.fetchone()[0]
        print(f"\nVerification: {total} rows in raw_opsd_energy")

        cur.execute("""
            SELECT column_name, data_type
            FROM information_schema.columns
            WHERE table_name = 'RAW_OPSD_ENERGY'
              AND table_schema = 'RAW'
            ORDER BY ordinal_position
            LIMIT 10;
        """)
        print("\nFirst 10 columns:")
        for row in cur.fetchall():
            print(f"  {row[0]:50s} {row[1]}")

        cur.execute("""
            SELECT COUNT(*)
            FROM information_schema.columns
            WHERE table_name = 'RAW_OPSD_ENERGY'
              AND table_schema = 'RAW';
        """)
        col_count = cur.fetchone()[0]
        print(f"\nTotal columns: {col_count}")

        print("\nDone. Raw data loaded successfully.")

    finally:
        cur.close()
        conn.close()


if __name__ == "__main__":
    main()
