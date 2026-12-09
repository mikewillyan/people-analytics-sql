-- ============================================================================
-- 04_retention_cohorts.sql
-- 3-, 6-, and 12-Month Employee Retention Cohorts & Behavioral Segmentation
-- Demonstrates: Cohort Eligibility Gates, Date Arithmetic, Multi-Dim Rollups
-- ============================================================================

-- 1. Quarterly Hire Cohorts: 3-, 6-, and 12-Month Retention Rates
-- Reference snapshot date: 2025-12-31
WITH employee_tenure AS (
    SELECT
        e.employee_id,
        DATE_TRUNC('quarter', e.hire_date)::DATE AS hire_cohort_quarter,
        e.hire_date,
        e.termination_date,
        COALESCE(e.termination_date, DATE '2025-12-31') - e.hire_date AS tenure_days,
        DATE '2025-12-31' - e.hire_date                               AS observable_days,
        e.behavioral_profile,
        e.performance_rating_90d,
        a.source_channel,
        r.role_family,
        r.region
    FROM fact_employees e
    JOIN fact_applications a ON e.application_id = a.application_id
    JOIN dim_requisitions r  ON e.req_id = r.req_id
)
SELECT
    hire_cohort_quarter,
    COUNT(*) AS cohort_hires,
    -- 3-Month (90d) Retention
    SUM(CASE WHEN observable_days >= 90 THEN 1 ELSE 0 END) AS eligible_3m,
    ROUND(
        100.0 * SUM(CASE WHEN observable_days >= 90 AND tenure_days >= 90 THEN 1 ELSE 0 END)
        / NULLIF(SUM(CASE WHEN observable_days >= 90 THEN 1 ELSE 0 END), 0),
        2
    ) AS retention_3m_pct,
    -- 6-Month (180d) Retention
    SUM(CASE WHEN observable_days >= 180 THEN 1 ELSE 0 END) AS eligible_6m,
    ROUND(
        100.0 * SUM(CASE WHEN observable_days >= 180 AND tenure_days >= 180 THEN 1 ELSE 0 END)
        / NULLIF(SUM(CASE WHEN observable_days >= 180 THEN 1 ELSE 0 END), 0),
        2
    ) AS retention_6m_pct,
    -- 12-Month (365d) Retention
    SUM(CASE WHEN observable_days >= 365 THEN 1 ELSE 0 END) AS eligible_12m,
    ROUND(
        100.0 * SUM(CASE WHEN observable_days >= 365 AND tenure_days >= 365 THEN 1 ELSE 0 END)
        / NULLIF(SUM(CASE WHEN observable_days >= 365 THEN 1 ELSE 0 END), 0),
        2
    ) AS retention_12m_pct
FROM employee_tenure
GROUP BY hire_cohort_quarter
ORDER BY hire_cohort_quarter;


-- 2. Retention & 90-Day Performance by Source Channel & Behavioral Profile
WITH emp_enriched AS (
    SELECT
        e.employee_id,
        a.source_channel,
        e.behavioral_profile,
        e.performance_rating_90d,
        COALESCE(e.termination_date, DATE '2025-12-31') - e.hire_date AS tenure_days,
        DATE '2025-12-31' - e.hire_date                               AS observable_days
    FROM fact_employees e
    JOIN fact_applications a ON e.application_id = a.application_id
)
SELECT
    source_channel,
    behavioral_profile,
    COUNT(*)                             AS total_hires,
    ROUND(AVG(performance_rating_90d), 2) AS avg_90d_rating,
    ROUND(
        100.0 * SUM(CASE WHEN observable_days >= 365 AND tenure_days >= 365 THEN 1 ELSE 0 END)
        / NULLIF(SUM(CASE WHEN observable_days >= 365 THEN 1 ELSE 0 END), 0),
        2
    ) AS retention_12m_pct
FROM emp_enriched
GROUP BY source_channel, behavioral_profile
ORDER BY retention_12m_pct DESC;


-- 3. 12-Month Retention by Role Family & Region
WITH emp_role AS (
    SELECT
        r.role_family,
        r.region,
        COALESCE(e.termination_date, DATE '2025-12-31') - e.hire_date AS tenure_days,
        DATE '2025-12-31' - e.hire_date                               AS observable_days
    FROM fact_employees e
    JOIN dim_requisitions r ON e.req_id = r.req_id
    WHERE DATE '2025-12-31' - e.hire_date >= 365
)
SELECT
    role_family,
    COUNT(*) AS eligible_12m_hires,
    ROUND(100.0 * SUM(CASE WHEN tenure_days >= 365 THEN 1 ELSE 0 END) / COUNT(*), 2) AS retention_12m_pct
FROM emp_role
GROUP BY role_family
ORDER BY retention_12m_pct DESC;
