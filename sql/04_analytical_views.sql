CREATE OR REPLACE VIEW vw_recruitment_funnel_summary AS
WITH stage_counts AS (
    SELECT
        r.role_family,
        e.stage_order,
        e.stage_name,
        COUNT(DISTINCT e.application_id) AS candidates_entered
    FROM fact_stage_events e
    JOIN fact_applications a ON e.application_id = a.application_id
    JOIN dim_requisitions r  ON a.req_id = r.req_id
    GROUP BY r.role_family, e.stage_order, e.stage_name
)
SELECT
    role_family,
    stage_order,
    stage_name,
    candidates_entered,
    LAG(candidates_entered) OVER (PARTITION BY role_family ORDER BY stage_order) AS prev_stage_candidates,
    ROUND(
        100.0 * candidates_entered / NULLIF(LAG(candidates_entered) OVER (PARTITION BY role_family ORDER BY stage_order), 0),
        2
    ) AS step_conversion_pct
FROM stage_counts;


CREATE OR REPLACE VIEW vw_recruiter_sla_scorecard AS
SELECT
    rec.recruiter_id,
    rec.recruiter_name,
    rec.region,
    rec.seniority,
    COUNT(req.req_id)                                              AS total_reqs_assigned,
    SUM(CASE WHEN req.req_status = 'Filled' THEN 1 ELSE 0 END)     AS filled_reqs,
    ROUND(AVG(CASE WHEN req.req_status = 'Filled'
                   THEN (req.closed_date - req.opened_date) END), 1) AS avg_time_to_fill_days,
    ROUND(100.0 * SUM(CASE WHEN req.req_status = 'Filled'
                            AND (req.closed_date - req.opened_date) <= req.sla_target_days
                           THEN 1 ELSE 0 END)
          / NULLIF(SUM(CASE WHEN req.req_status = 'Filled' THEN 1 ELSE 0 END), 0), 2) AS sla_adherence_pct
FROM dim_recruiters rec
LEFT JOIN dim_requisitions req ON rec.recruiter_id = req.recruiter_id
GROUP BY 1, 2, 3, 4;


CREATE OR REPLACE VIEW vw_retention_cohort_matrix AS
WITH params AS (
    SELECT DATE '2025-12-31' AS as_of_date
)
SELECT
    DATE_TRUNC('quarter', e.hire_date)::DATE AS hire_cohort_quarter,
    r.role_family,
    a.source_channel,
    e.behavioral_profile,
    COUNT(*) AS hires,
    SUM(CASE WHEN p.as_of_date - e.hire_date >= 90 THEN 1 ELSE 0 END) AS eligible_3m,
    SUM(CASE WHEN p.as_of_date - e.hire_date >= 90
              AND COALESCE(e.termination_date, p.as_of_date) - e.hire_date >= 90 THEN 1 ELSE 0 END) AS retained_3m,
    SUM(CASE WHEN p.as_of_date - e.hire_date >= 180 THEN 1 ELSE 0 END) AS eligible_6m,
    SUM(CASE WHEN p.as_of_date - e.hire_date >= 180
              AND COALESCE(e.termination_date, p.as_of_date) - e.hire_date >= 180 THEN 1 ELSE 0 END) AS retained_6m,
    SUM(CASE WHEN p.as_of_date - e.hire_date >= 365 THEN 1 ELSE 0 END) AS eligible_12m,
    SUM(CASE WHEN p.as_of_date - e.hire_date >= 365
              AND COALESCE(e.termination_date, p.as_of_date) - e.hire_date >= 365 THEN 1 ELSE 0 END) AS retained_12m
FROM fact_employees e
CROSS JOIN params p
JOIN fact_applications a ON e.application_id = a.application_id
JOIN dim_requisitions r  ON e.req_id = r.req_id
GROUP BY 1, 2, 3, 4;
