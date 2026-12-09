"""Execute all People Analytics SQL scripts locally against CSVs using DuckDB."""

from pathlib import Path
import duckdb

ROOT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT_DIR / "data"
SQL_DIR = ROOT_DIR / "sql"

TABLES = [
    "dim_recruiters",
    "dim_requisitions",
    "fact_applications",
    "fact_employees",
    "fact_stage_events",
]


def load_tables(con: duckdb.DuckDBPyConnection) -> None:
    """Register all CSV datasets as DuckDB tables."""
    for table in TABLES:
        csv_path = (DATA_DIR / f"{table}.csv").as_posix()
        con.execute(f"CREATE OR REPLACE TABLE {table} AS SELECT * FROM read_csv_auto('{csv_path}');")
        count = con.execute(f"SELECT COUNT(*) FROM {table};").fetchone()[0]
        print(f"Loaded {table:<20} -> {count:,} rows")


def run_sql_file(con: duckdb.DuckDBPyConnection, sql_file: Path) -> None:
    """Execute semicolon-separated statements in a SQL file and preview results."""
    print(f"\n=== Running {sql_file.name} ===")
    statements = [s.strip() for s in sql_file.read_text(encoding="utf-8").split(";") if s.strip()]
    for idx, stmt in enumerate(statements, start=1):
        cur = con.execute(stmt)
        if cur.description is not None:
            df = cur.fetchdf()
            print(f"-- Statement {idx}: {len(df)} rows --")
            print(df.head(15).to_string(index=False))


def main() -> None:
    con = duckdb.connect(database=":memory:")
    load_tables(con)

    for sql_name in [
        "01_funnel_and_bottlenecks.sql",
        "02_hiring_sla_and_recruiters.sql",
        "03_retention_cohorts.sql",
        "04_analytical_views.sql",
    ]:
        run_sql_file(con, SQL_DIR / sql_name)

    print("\n=== Verifying vw_retention_cohort_matrix columns ===")
    cols = con.sql("DESCRIBE vw_retention_cohort_matrix").df()["column_name"].tolist()
    print(cols)


if __name__ == "__main__":
    main()
