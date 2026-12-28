"""
Copy only the finished MARTS tables into one small DuckDB file that the live
dashboard downloads (raw ads and full job descriptions stay out of it).

    python ingestion/export_marts.py            # writes data/marts.duckdb
"""

import argparse
from pathlib import Path

import duckdb

DATA = Path(__file__).resolve().parent.parent / "data"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--db", type=Path, default=DATA / "job_market_db.duckdb")
    parser.add_argument("--out", type=Path, default=DATA / "marts.duckdb")
    args = parser.parse_args()

    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.unlink(missing_ok=True)
    con = duckdb.connect()
    con.execute(f"attach '{args.db.as_posix()}' as src (read_only)")
    con.execute(f"attach '{args.out.as_posix()}' as dst")
    con.execute("create schema dst.marts")
    tables = [r[0] for r in con.execute(
        "select table_name from duckdb_tables() where database_name = 'src' and schema_name = 'marts' order by 1"
    ).fetchall()]
    if not tables:
        raise SystemExit("No MARTS tables found — run dbt build first.")
    for t in tables:
        con.execute(f'create table dst.marts."{t}" as select * from src.marts."{t}"')
        rows = con.execute(f'select count(*) from dst.marts."{t}"').fetchone()[0]
        print(f"  {t:<24}{rows:>9,} rows")
    con.close()
    print(f"Wrote {args.out} ({args.out.stat().st_size / 1e6:.1f} MB)")


if __name__ == "__main__":
    main()
