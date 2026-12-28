"""
Load the job-ad CSV files into a local DuckDB file (free, no account needed):
data/job_market_db.duckdb, table RAW.JOB_POSTINGS — the same raw table that
load_to_snowflake.py fills on Snowflake. The table is rebuilt on every run.

Usage:
    python ingestion/load_to_duckdb.py --file data/job_postings.csv data/jobtech_sweden.csv
"""

import argparse
import sys
from pathlib import Path

import duckdb

DATA = Path(__file__).resolve().parent.parent / "data"
COLUMNS = ["job_id", "job_title", "company_name", "location", "experience_required",
           "salary_range", "work_mode", "posted_date", "job_description", "source_site"]


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--file", type=Path, nargs="+",
                        default=[DATA / "job_postings.csv", DATA / "jobtech_sweden.csv"])
    parser.add_argument("--db", type=Path, default=DATA / "job_market_db.duckdb")
    args = parser.parse_args()

    for f in args.file:
        if not f.exists():
            sys.exit(f"File not found: {f}\nRun data_generator/generate_job_postings.py "
                     "and ingestion/fetch_jobtech.py first.")

    con = duckdb.connect(str(args.db))
    con.execute("create schema if not exists raw")
    # Everything lands as VARCHAR: raw data is messy, dbt does the typing.
    con.execute("create or replace table raw.job_postings ("
                + ", ".join(f"{c} varchar" for c in COLUMNS)
                + ", _file_name varchar, _loaded_at timestamptz default current_timestamp)")
    for f in args.file:
        con.execute(f"""
            insert into raw.job_postings ({', '.join(COLUMNS)}, _file_name)
            select {', '.join(COLUMNS)}, ?
            from read_csv(?, header = true, all_varchar = true, delim = ',', quote = '"', escape = '"',
                          nullstr = ['', 'NULL', 'null'])
        """, [f.name, str(f)])
        print(f"Loaded {f.name}")
    count = con.execute("select count(*) from raw.job_postings").fetchone()[0]
    con.close()
    print(f"Done. RAW.JOB_POSTINGS now has {count:,} rows.")


if __name__ == "__main__":
    main()
