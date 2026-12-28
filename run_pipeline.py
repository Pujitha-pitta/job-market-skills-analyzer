"""
Run the whole pipeline in one go:

    1. generate data/job_postings.csv          (sample data, 8 countries)
    2. download data/jobtech_sweden.csv         (real live Swedish ads, JobTech API)
    3. reload both into RAW.JOB_POSTINGS
    4. dbt build --full-refresh                 (seeds, all models, all tests)
    5. write data/marts.duckdb for the dashboard (DuckDB only)

    .\\.venv\\Scripts\\python.exe run_pipeline.py                         # free, local DuckDB file
    .\\.venv\\Scripts\\python.exe run_pipeline.py --warehouse snowflake   # your Snowflake account

For Snowflake it asks for your login once; it is only kept in memory while this
runs (nothing is written to disk).
"""

import argparse
import getpass
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
PY = sys.executable

parser = argparse.ArgumentParser()
parser.add_argument("--warehouse", choices=["duckdb", "snowflake"], default=os.environ.get("DBT_TARGET", "duckdb"))
snowflake = parser.parse_args().warehouse == "snowflake"

env = os.environ.copy()
env["DBT_TARGET"] = "snowflake" if snowflake else "duckdb"
if snowflake:
    if not env.get("SNOWFLAKE_ACCOUNT"):
        env["SNOWFLAKE_ACCOUNT"] = input("Snowflake account identifier (e.g. ORGNAME-ACCOUNTNAME): ").strip()
    if not env.get("SNOWFLAKE_USER"):
        env["SNOWFLAKE_USER"] = input("Snowflake login name (your sign-up email): ").strip()
    if not env.get("SNOWFLAKE_PASSWORD"):
        env["SNOWFLAKE_PASSWORD"] = getpass.getpass(f"Snowflake password for {env['SNOWFLAKE_USER']}: ")
env.setdefault("DBT_ENGINE_MANAGE_STATE", "false")   # keep dbt's optional cloud "State" feature off

files = ["--file", "data/job_postings.csv", "data/jobtech_sweden.csv"]
load = [PY, "ingestion/load_to_snowflake.py", "--truncate"] if snowflake else [PY, "ingestion/load_to_duckdb.py"]
steps = [
    ("Generate sample job postings (8 countries)", [PY, "data_generator/generate_job_postings.py"], ROOT),
    ("Download real Swedish job ads (JobTech)", [PY, "ingestion/fetch_jobtech.py"], ROOT),
    (f"Load into {'Snowflake' if snowflake else 'DuckDB'}", load + files, ROOT),
    ("dbt build", [PY, "run_dbt.py", "build", "--full-refresh"], ROOT / "dbt_project"),
]
if not snowflake:
    steps.append(("Export the marts for the dashboard", [PY, "ingestion/export_marts.py"], ROOT))
for i, (name, cmd, cwd) in enumerate(steps, start=1):
    print(f"\n=== Step {i}/{len(steps)}: {name} ===", flush=True)
    if subprocess.call(cmd, cwd=cwd, env=env) != 0:
        sys.exit(f"\nStopped: step '{name}' failed (see the messages above).")

print("\nAll done. Start the dashboard with:  cd dashboard; ..\\.venv\\Scripts\\python.exe run_dashboard.py")
