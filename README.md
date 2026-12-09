<div align="right">
  <strong>🇺🇸 English</strong> | <a href="./README.pt.md">🇧🇷🇵🇹 Português</a>
</div>

# People Analytics: Recruitment Funnel, Hiring SLA & Retention Cohorts

**Advanced SQL Analytics Project (PostgreSQL / DuckDB)** | `SQL (CTEs • Window Functions • Views • Cohorts)` • `People Analytics`

---

## 1. Business Problem

Growing Technology and Operations teams struggle with three connected talent bottlenecks:
1. **Opaque Recruitment Funnels:** Leaders lack stage-by-stage visibility into where qualified candidates drop off or stall.
2. **Missed Hiring SLAs & Uneven Recruiter Load:** Without standardized SLA tracking across ~25 recruiters, high-volume teams miss time-to-fill targets on critical technical roles.
3. **Early Attrition (3-, 6-, and 12-Month Cohorts):** Hiring fast without tracking post-hire retention and behavioral fit leads to costly turnover within the first year.

This project analyzes **1,800 requisitions**, **22,480 applications**, **49,087 stage transitions**, and **1,455 hires** (`2023–2025`) using **Advanced SQL** to diagnose bottlenecks, benchmark recruiter SLAs, and map retention drivers.

---

## 2. Executive Summary & SQL-Driven Insights

### 1. End-to-End Recruitment Funnel
![End-to-End Recruitment Funnel](./assets/chart_01_recruitment_funnel.png)
- **Finding:** Out of `22,480` sourced candidates, `1,455` (`6.5%`) were hired. **Screening** filters `52.5%` of initial applicants (`47.5%` pass), while **Technical Interview** is the sharpest operational delay in *Data & BI* and *Engineering* (median dwell time jumps to `9.0` days vs. `5.0–6.0` days elsewhere), and **Referral** candidates reach the technical stage at `27.99%` (vs. `17.63%–17.97%` for job boards/LinkedIn).
- **Recommended Action:** Standardize pre-screening scorecards before Technical Interview and expand internal **Referral** incentives for *Data & BI* and *Engineering* roles.

<details>
<summary>🔍 View SQL Query — Recruitment Funnel & Step Conversion</summary>

```sql
WITH stage_counts AS (
    SELECT
        e.stage_order,
        e.stage_name,
        COUNT(DISTINCT e.application_id) AS candidates_entered
    FROM fact_stage_events e
    GROUP BY e.stage_order, e.stage_name
),
funnel_with_prev AS (
    SELECT
        stage_order,
        stage_name,
        candidates_entered,
        FIRST_VALUE(candidates_entered) OVER (ORDER BY stage_order) AS total_sourced,
        LAG(candidates_entered) OVER (ORDER BY stage_order)         AS prev_stage_candidates
    FROM stage_counts
)
SELECT
    stage_order,
    stage_name,
    candidates_entered,
    ROUND(100.0 * candidates_entered / NULLIF(prev_stage_candidates, 0), 2) AS step_conversion_pct,
    ROUND(100.0 * candidates_entered / NULLIF(total_sourced, 0), 2)         AS cumulative_conversion_pct
FROM funnel_with_prev
ORDER BY stage_order;
```

</details>

---

### 2. Hiring SLA Adherence & Recruiter Workload
![Hiring SLA Adherence by Role Family](./assets/chart_02_sla_adherence.png)
- **Finding:** *Commercial (Sales)* (`68.2%` SLA adherence) and *Corporate* (`63.7%`) lead SLA performance, whereas **Engineering (`29.3%`)** and **Data & BI (`30.9%`)** severely miss their targets. `NTILE(4)` workload analysis shows top-quartile recruiters managing `130–194` requisitions (`€4.7M–€6.8M` in compensation budget) average `46%–52%` SLA adherence.
- **Recommended Action:** Set concurrent requisition caps for overloaded recruiters (top workload quartile, `130+` requisitions) and establish dedicated technical interview panels to accelerate *Engineering* and *Data & BI* hiring.

<details>
<summary>🔍 View SQL Query — Hiring SLA Adherence by Role Family</summary>

```sql
WITH filled_reqs AS (
    SELECT
        req_id,
        role_family,
        department,
        sla_target_days,
        budget_eur,
        (closed_date - opened_date) AS time_to_fill_days,
        CASE
            WHEN (closed_date - opened_date) <= sla_target_days THEN 1
            ELSE 0
        END AS met_sla
    FROM dim_requisitions
    WHERE req_status = 'Filled'
      AND closed_date IS NOT NULL
)
SELECT
    role_family,
    department,
    COUNT(*)                                           AS filled_roles,
    ROUND(AVG(sla_target_days), 1)                     AS avg_sla_target_days,
    ROUND(AVG(time_to_fill_days), 1)                   AS avg_time_to_fill_days,
    ROUND(AVG(time_to_fill_days - sla_target_days), 1) AS avg_sla_variance_days,
    ROUND(100.0 * SUM(met_sla) / COUNT(*), 2)          AS sla_adherence_pct,
    ROUND(SUM(budget_eur), 2)                          AS total_budget_managed_eur
FROM filled_reqs
GROUP BY role_family, department
ORDER BY sla_adherence_pct ASC;
```

</details>

---

### 3. 3-, 6-, and 12-Month Retention Cohorts & Behavioral Fit
![Quarterly Hire Cohorts Retention](./assets/chart_03_retention_cohorts.png)
- **Finding:** Across mature cohorts (`2023–2024`), **3-month retention** averages `88%–97%`, **6-month retention** `83%–92%`, and **12-month retention** `76%–86%`. By role family, **Data & BI leads 12-month retention (`84.50%`)**, while **Field Operations lags (`76.50%`)**. *Referral* hires with `Execution-Driven` (`89.47%` 12m retention, `3.99` 90-day rating) and `Analytical` (`88.57%`, `3.88` rating) profiles outperform other channels.
- **Recommended Action:** Target onboarding check-ins at days `60` and `120` for *Field Operations* hires and incorporate structured behavioral fit alignment during HR interviews.

<details>
<summary>🔍 View SQL Query — 3-, 6-, and 12-Month Retention Cohorts</summary>

```sql
WITH params AS (
    SELECT DATE '2025-12-31' AS as_of_date
),
employee_tenure AS (
    SELECT
        e.employee_id,
        DATE_TRUNC('quarter', e.hire_date)::DATE                 AS hire_cohort_quarter,
        COALESCE(e.termination_date, p.as_of_date) - e.hire_date AS tenure_days,
        p.as_of_date - e.hire_date                               AS observable_days
    FROM fact_employees e
    CROSS JOIN params p
)
SELECT
    hire_cohort_quarter,
    COUNT(*) AS cohort_hires,
    SUM(CASE WHEN observable_days >= 90 THEN 1 ELSE 0 END) AS eligible_3m,
    ROUND(100.0 * SUM(CASE WHEN observable_days >= 90 AND tenure_days >= 90 THEN 1 ELSE 0 END)
          / NULLIF(SUM(CASE WHEN observable_days >= 90 THEN 1 ELSE 0 END), 0), 2) AS retention_3m_pct,
    SUM(CASE WHEN observable_days >= 180 THEN 1 ELSE 0 END) AS eligible_6m,
    ROUND(100.0 * SUM(CASE WHEN observable_days >= 180 AND tenure_days >= 180 THEN 1 ELSE 0 END)
          / NULLIF(SUM(CASE WHEN observable_days >= 180 THEN 1 ELSE 0 END), 0), 2) AS retention_6m_pct,
    SUM(CASE WHEN observable_days >= 365 THEN 1 ELSE 0 END) AS eligible_12m,
    ROUND(100.0 * SUM(CASE WHEN observable_days >= 365 AND tenure_days >= 365 THEN 1 ELSE 0 END)
          / NULLIF(SUM(CASE WHEN observable_days >= 365 THEN 1 ELSE 0 END), 0), 2) AS retention_12m_pct
FROM employee_tenure
GROUP BY hire_cohort_quarter
HAVING SUM(CASE WHEN observable_days >= 90 THEN 1 ELSE 0 END) >= 20
ORDER BY hire_cohort_quarter;
```

</details>

---

## 3. Advanced SQL Scripts

| SQL Script | Key Techniques & Business Logic |
| :--- | :--- |
| [`00_schema_and_load.sql`](./sql/00_schema_and_load.sql) | Star-schema **DDL** (`dim_*` & `fact_*` tables with PK/FK constraints) and PostgreSQL `\copy` loader |
| [`01_funnel_and_bottlenecks.sql`](./sql/01_funnel_and_bottlenecks.sql) | Chained **CTEs**, `FIRST_VALUE()`, `LAG()` step conversion, `PERCENTILE_CONT(0.5)` median stage dwell time, `SUM() OVER (PARTITION BY ...)` drop-off share |
| [`02_hiring_sla_and_recruiters.sql`](./sql/02_hiring_sla_and_recruiters.sql) | SLA variance calculation, **1-on-1 Recruiter Scorecard**, `NTILE(4)` workload quartiles, `DENSE_RANK()` SLA ranking (`NULLS LAST`) |
| [`03_retention_cohorts.sql`](./sql/03_retention_cohorts.sql) | **3-, 6-, and 12-month cohort** eligibility gates (`observable_days >= 90/180/365`), centralized `params` CTE, multi-dimensional channel & behavioral segmentation |
| [`04_analytical_views.sql`](./sql/04_analytical_views.sql) | Reusable BI Views (`vw_recruitment_funnel_summary`, `vw_recruiter_sla_scorecard`, `vw_retention_cohort_matrix` with `eligible_*` denominators) |

- **Data Dictionary:** [`docs/data_dictionary.md`](./docs/data_dictionary.md)

---

## 4. How to Reproduce

### Option A — 1-Click Local Run via DuckDB (No DB Server Required)
```bash
pip install duckdb pandas
python python/run_sql_duckdb.py
```

### Option B — PostgreSQL (`psql`)
```bash
psql -d people_analytics -f sql/00_schema_and_load.sql
# Uncomment and run the \copy commands in 00_schema_and_load.sql, then execute:
psql -d people_analytics -f sql/01_funnel_and_bottlenecks.sql
psql -d people_analytics -f sql/02_hiring_sla_and_recruiters.sql
psql -d people_analytics -f sql/03_retention_cohorts.sql
psql -d people_analytics -f sql/04_analytical_views.sql
```
