-- ============================================================================
-- 03_hiring_sla_and_recruiters.sql
-- Hiring SLA Adherence, Time-to-Fill & Recruiter 1-on-1 Performance Scorecard
-- Demonstrates: CTEs, NTILE(), DENSE_RANK(), Case-Based SLA Bucketing
-- ============================================================================

-- 1. Hiring SLA Adherence by Role Family & Department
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
    COUNT(*)                                          AS filled_roles,
    ROUND(AVG(sla_target_days), 1)                    AS avg_sla_target_days,
    ROUND(AVG(time_to_fill_days), 1)                  AS avg_time_to_fill_days,
    ROUND(AVG(time_to_fill_days - sla_target_days), 1) AS avg_sla_variance_days,
    ROUND(100.0 * SUM(met_sla) / COUNT(*), 2)         AS sla_adherence_pct,
    ROUND(SUM(budget_eur), 2)                         AS total_budget_managed_eur
FROM filled_reqs
GROUP BY role_family, department
ORDER BY sla_adherence_pct ASC;


-- 2. Recruiter Performance Scorecard (1-on-1 Review Metrics + Workload Quartiles)
WITH recruiter_stats AS (
    SELECT
        rec.recruiter_id,
        rec.recruiter_name,
        rec.region,
        rec.seniority,
        rec.target_monthly_roles,
        COUNT(req.req_id)                                              AS total_reqs_assigned,
        SUM(CASE WHEN req.req_status = 'Filled' THEN 1 ELSE 0 END)     AS filled_reqs,
        SUM(CASE WHEN req.req_status = 'Cancelled' THEN 1 ELSE 0 END)  AS cancelled_reqs,
        ROUND(AVG(CASE WHEN req.req_status = 'Filled'
                       THEN (req.closed_date - req.opened_date) END), 1) AS avg_time_to_fill_days,
        ROUND(100.0 * SUM(CASE WHEN req.req_status = 'Filled'
                                AND (req.closed_date - req.opened_date) <= req.sla_target_days
                               THEN 1 ELSE 0 END)
              / NULLIF(SUM(CASE WHEN req.req_status = 'Filled' THEN 1 ELSE 0 END), 0), 2) AS sla_adherence_pct,
        ROUND(SUM(CASE WHEN req.req_status = 'Filled' THEN req.budget_eur ELSE 0 END), 2) AS filled_budget_eur
    FROM dim_recruiters rec
    LEFT JOIN dim_requisitions req ON rec.recruiter_id = req.recruiter_id
    GROUP BY 1, 2, 3, 4, 5
)
SELECT
    recruiter_id,
    recruiter_name,
    region,
    seniority,
    total_reqs_assigned,
    filled_reqs,
    avg_time_to_fill_days,
    sla_adherence_pct,
    filled_budget_eur,
    NTILE(4) OVER (ORDER BY total_reqs_assigned DESC)   AS workload_quartile,
    DENSE_RANK() OVER (ORDER BY sla_adherence_pct DESC) AS sla_rank
FROM recruiter_stats
ORDER BY sla_adherence_pct DESC;
