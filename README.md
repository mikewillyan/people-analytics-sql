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

This project models **1,800 requisitions**, **22,480 applications**, **49,087 stage transitions**, and **1,455 hires** (`2023–2025`) in an **Advanced SQL** analytical layer to diagnose bottlenecks, benchmark recruiter SLAs, and map retention drivers.

---

## 2. Executive Summary & SQL-Driven Insights

### 1. End-to-End Recruitment Funnel & Technical Bottleneck
![End-to-End Recruitment Funnel](./assets/chart_01_recruitment_funnel.png)
- **Finding:** Out of `22,480` sourced candidates, `1,455` (`6.47%`) were hired. While **Screening** filters `47.5%` of applicants, **Technical Interview** is the sharpest operational bottleneck in *Data & BI* and *Engineering*: median stage duration jumps to **`9.0` days** (vs. `5.0–6.0` days in other stages), and **Referral** candidates reach the technical stage at `27.99%` (vs. `17.63%–17.97%` for job boards/LinkedIn).
- **Recommended Action:** Standardize pre-screening scorecards before Technical Interview and expand internal **Referral** incentives for *Data & BI* and *Engineering* roles.

### 2. Hiring SLA Adherence & Recruiter Workload
![Hiring SLA Adherence by Role Family](./assets/chart_02_sla_adherence.png)
- **Finding:** *Commercial (Sales)* (`68.2%` SLA adherence, avg `38d`) and *Corporate* (`63.7%`, avg `40d`) lead SLA performance, whereas **Engineering (`29.3%`, avg `59d`)** and **Data & BI (`30.9%`, avg `62d`)** severely miss their `52.5d–60d` targets. `NTILE(4)` workload analysis shows top-quartile recruiters managing `130–194` requisitions (`€4.7M–€6.8M` in compensation budget) average `46%–52%` SLA adherence.
- **Recommended Action:** Rebalance requisition caps for `NTILE(4) = 1` recruiters and introduce fast-track technical panels for *Engineering* and *Data & BI*.

### 3. 3-, 6-, and 12-Month Retention Cohorts & Behavioral Fit
![Quarterly Hire Cohorts Retention](./assets/chart_03_retention_cohorts.png)
- **Finding:** Across mature cohorts (`2023–2024`), **3-month retention** averages `88%–97%`, **6-month retention** `83%–92%`, and **12-month retention** `76%–86%`. By role family, **Data & BI leads 12-month retention (`84.50%`)**, while **Field Operations lags (`76.50%`)**. *Referral* hires with `Execution-Driven` (`89.47%` 12m retention, `3.99` 90-day rating) and `Analytical` (`88.57%`, `3.88` rating) profiles outperform industry averages.
- **Recommended Action:** Target onboarding check-ins at days `60` and `120` for *Field Operations* hires and incorporate structured behavioral fit alignment during HR interviews.

---

## 3. Advanced SQL Techniques Demonstrated

| SQL Script | Key Techniques & Business Logic |
| :--- | :--- |
| [`01_schema.sql`](./sql/01_schema.sql) | Normalized relational DDL (`PK`/`FK` constraints) + composite indexes for funnel, SLA, and cohort queries |
| [`02_funnel_and_bottlenecks.sql`](./sql/02_funnel_and_bottlenecks.sql) | Chained **CTEs**, `FIRST_VALUE()`, `LAG()` step conversion, `PERCENTILE_CONT(0.5)` median stage dwell time, `SUM() OVER (PARTITION BY ...)` drop-off share |
| [`03_hiring_sla_and_recruiters.sql`](./sql/03_hiring_sla_and_recruiters.sql) | SLA variance calculation, **1-on-1 Recruiter Scorecard**, `NTILE(4)` workload quartiles, `DENSE_RANK()` SLA ranking |
| [`04_retention_cohorts.sql`](./sql/04_retention_cohorts.sql) | **3-, 6-, and 12-month cohort** eligibility gates (`observable_days >= 90/180/365`), date arithmetic, multi-dimensional channel & behavioral segmentation |
| [`05_analytical_views.sql`](./sql/05_analytical_views.sql) | Reusable BI Views (`vw_recruitment_funnel_summary`, `vw_recruiter_sla_scorecard`, `vw_retention_cohort_matrix`) |

- **Data Dictionary:** [`docs/data_dictionary.md`](./docs/data_dictionary.md)

---

## 4. How to Run (DuckDB or PostgreSQL)

All `.sql` scripts are compatible with **PostgreSQL** and **DuckDB**. To load the CSVs from `data/` into DuckDB and run any analytical script:

```sql
-- Execute 01_schema.sql, then load data/*.csv:
INSERT INTO dim_recruiters    SELECT * FROM read_csv_auto('data/dim_recruiters.csv', header=true);
INSERT INTO dim_requisitions  SELECT * FROM read_csv_auto('data/dim_requisitions.csv', header=true);
INSERT INTO fact_applications SELECT * FROM read_csv_auto('data/fact_applications.csv', header=true);
INSERT INTO fact_stage_events SELECT * FROM read_csv_auto('data/fact_stage_events.csv', header=true);
INSERT INTO fact_employees    SELECT * FROM read_csv_auto('data/fact_employees.csv', header=true);
```
