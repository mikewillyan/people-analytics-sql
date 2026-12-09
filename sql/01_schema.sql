-- ============================================================================
-- 01_schema.sql
-- Relational ATS + HRIS Schema (PostgreSQL / DuckDB compatible)
-- ============================================================================

CREATE TABLE IF NOT EXISTS dim_recruiters (
    recruiter_id          VARCHAR(20) PRIMARY KEY,
    recruiter_name        VARCHAR(100) NOT NULL,
    region                VARCHAR(50)  NOT NULL,
    seniority             VARCHAR(20)  NOT NULL,
    target_monthly_roles  INTEGER      NOT NULL
);

CREATE TABLE IF NOT EXISTS dim_requisitions (
    req_id           VARCHAR(20) PRIMARY KEY,
    role_title       VARCHAR(120) NOT NULL,
    role_family      VARCHAR(50)  NOT NULL,
    seniority_level  VARCHAR(20)  NOT NULL,
    department       VARCHAR(60)  NOT NULL,
    region           VARCHAR(50)  NOT NULL,
    recruiter_id     VARCHAR(20)  NOT NULL REFERENCES dim_recruiters(recruiter_id),
    opened_date      DATE         NOT NULL,
    closed_date      DATE,
    sla_target_days  INTEGER      NOT NULL,
    budget_eur       DECIMAL(10,2) NOT NULL,
    req_status       VARCHAR(20)  NOT NULL
);

CREATE TABLE IF NOT EXISTS fact_applications (
    application_id    VARCHAR(20) PRIMARY KEY,
    req_id            VARCHAR(20) NOT NULL REFERENCES dim_requisitions(req_id),
    candidate_id      VARCHAR(20) NOT NULL,
    source_channel    VARCHAR(40) NOT NULL,
    applied_date      DATE        NOT NULL,
    final_stage       VARCHAR(40) NOT NULL,
    outcome           VARCHAR(30) NOT NULL,
    rejection_reason  VARCHAR(100)
);

CREATE TABLE IF NOT EXISTS fact_stage_events (
    event_id        VARCHAR(20) PRIMARY KEY,
    application_id  VARCHAR(20) NOT NULL REFERENCES fact_applications(application_id),
    stage_name      VARCHAR(40) NOT NULL,
    stage_order     INTEGER     NOT NULL,
    entered_at      TIMESTAMP   NOT NULL,
    exited_at       TIMESTAMP,
    stage_passed    BOOLEAN     NOT NULL
);

CREATE TABLE IF NOT EXISTS fact_employees (
    employee_id             VARCHAR(20) PRIMARY KEY,
    application_id          VARCHAR(20) NOT NULL REFERENCES fact_applications(application_id),
    req_id                  VARCHAR(20) NOT NULL REFERENCES dim_requisitions(req_id),
    hire_date               DATE        NOT NULL,
    termination_date        DATE,
    attrition_type          VARCHAR(20),
    behavioral_profile      VARCHAR(30) NOT NULL,
    performance_rating_90d  DECIMAL(3,1) NOT NULL
);

-- Analytical indexes for funnel, SLA, and cohort queries
CREATE INDEX IF NOT EXISTS idx_req_recruiter    ON dim_requisitions (recruiter_id, req_status);
CREATE INDEX IF NOT EXISTS idx_app_req_channel  ON fact_applications (req_id, source_channel);
CREATE INDEX IF NOT EXISTS idx_evt_app_stage    ON fact_stage_events (application_id, stage_order);
CREATE INDEX IF NOT EXISTS idx_emp_hire_date    ON fact_employees (hire_date, termination_date);
