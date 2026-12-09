from pathlib import Path
import duckdb

ROOT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT_DIR / "data"
SQL_DIR = ROOT_DIR / "sql"


def _load_duckdb():
    con = duckdb.connect(":memory:")
    for tbl in ["dim_recruiters", "dim_requisitions", "fact_applications", "fact_employees", "fact_stage_events"]:
        con.execute(f"CREATE TABLE {tbl} AS SELECT * FROM read_csv_auto('{(DATA_DIR / f'{tbl}.csv').as_posix()}');")
    return con


def test_analytical_views_and_cohort_denominators():
    con = _load_duckdb()
    for stmt in [s.strip() for s in (SQL_DIR / "04_analytical_views.sql").read_text(encoding="utf-8").split(";") if s.strip()]:
        con.execute(stmt)

    cols = con.execute("DESCRIBE vw_retention_cohort_matrix").fetchdf()["column_name"].tolist()
    for expected in ["eligible_3m", "retained_3m", "eligible_6m", "retained_6m", "eligible_12m", "retained_12m"]:
        assert expected in cols

    invalid_rows = con.execute(
        "SELECT COUNT(*) FROM vw_retention_cohort_matrix WHERE retained_12m > eligible_12m OR retained_6m > eligible_6m OR retained_3m > eligible_3m;"
    ).fetchone()[0]
    assert invalid_rows == 0


def test_retention_cohorts_respect_min_20_eligible_filter():
    con = _load_duckdb()
    first_stmt = (SQL_DIR / "03_retention_cohorts.sql").read_text(encoding="utf-8").split(";")[0]
    df = con.execute(first_stmt).fetchdf()
    assert (df["eligible_3m"] >= 20).all()


def test_recruiter_sla_ranking_places_nulls_last():
    con = _load_duckdb()
    con.execute("INSERT INTO dim_recruiters VALUES ('REC-99', 'Test Null', 'South BR', 'Junior', 10);")
    second_stmt = (SQL_DIR / "02_hiring_sla_and_recruiters.sql").read_text(encoding="utf-8").split(";")[1]
    df = con.execute(second_stmt).fetchdf()
    assert df.iloc[-1]["recruiter_id"] == "REC-99"
    assert df.iloc[-1]["sla_rank"] > 1
