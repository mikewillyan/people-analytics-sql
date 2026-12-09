-- ============================================================================
-- 02_funnel_and_bottlenecks.sql
-- End-to-End Recruitment Funnel, Step-by-Step Conversion & Stage Bottlenecks
-- Demonstrates: CTEs, LAG(), Conditional Aggregation, PERCENTILE_CONT
-- ============================================================================

-- 1. Overall Funnel Volume & Step-by-Step Conversion Rate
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


-- 2. Stage Bottleneck Duration (Avg & Median Days per Stage by Role Family)
WITH stage_durations AS (
    SELECT
        r.role_family,
        e.stage_order,
        e.stage_name,
        EXTRACT(EPOCH FROM (e.exited_at - e.entered_at)) / 86400.0 AS days_in_stage
    FROM fact_stage_events e
    JOIN fact_applications a ON e.application_id = a.application_id
    JOIN dim_requisitions r  ON a.req_id = r.req_id
    WHERE e.exited_at IS NOT NULL
      AND e.stage_name <> 'Hired'
)
SELECT
    role_family,
    stage_order,
    stage_name,
    COUNT(*)                                                          AS stage_transitions,
    ROUND(AVG(days_in_stage), 2)                                      AS avg_days_in_stage,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY days_in_stage), 2) AS median_days_in_stage
FROM stage_durations
GROUP BY role_family, stage_order, stage_name
ORDER BY role_family, stage_order;


-- 3. Source Channel Efficiency (Sourced -> Hired Conversion & Avg Time-to-Hire)
SELECT
    a.source_channel,
    COUNT(*)                                                          AS total_applications,
    SUM(CASE WHEN a.outcome = 'Hired' THEN 1 ELSE 0 END)              AS hires,
    ROUND(100.0 * SUM(CASE WHEN a.outcome = 'Hired' THEN 1 ELSE 0 END) / COUNT(*), 2) AS hire_rate_pct,
    ROUND(100.0 * SUM(CASE WHEN a.final_stage IN ('Technical Interview', 'Offer', 'Hired') THEN 1 ELSE 0 END) / COUNT(*), 2) AS reached_tech_pct
FROM fact_applications a
GROUP BY a.source_channel
ORDER BY hire_rate_pct DESC;


-- 4. Technical Interview & Offer Drop-Off Reasons by Role Family
SELECT
    r.role_family,
    a.final_stage,
    a.rejection_reason,
    COUNT(*) AS drop_off_count,
    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY r.role_family, a.final_stage),
        2
    ) AS share_within_stage_pct
FROM fact_applications a
JOIN dim_requisitions r ON a.req_id = r.req_id
WHERE a.final_stage IN ('Technical Interview', 'Offer')
  AND a.rejection_reason IS NOT NULL
GROUP BY r.role_family, a.final_stage, a.rejection_reason
ORDER BY r.role_family, a.final_stage, drop_off_count DESC;
