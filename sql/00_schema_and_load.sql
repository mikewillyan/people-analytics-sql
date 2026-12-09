-- People Analytics SQL: Schema DDL & Data Loader (PostgreSQL / DuckDB compatible)
-- Run from the repository root so relative CSV paths resolve cleanly.

DROP TABLE IF EXISTS fact_stage_events CASCADE;
DROP TABLE IF EXISTS fact_employees CASCADE;
DROP TABLE IF EXISTS fact_applications CASCADE;
DROP TABLE IF EXISTS dim_requisitions CASCADE;
DROP TABLE IF EXISTS dim_recruiters CASCADE;

CREATE TABLE dim_recruiters (
    recruiter_id         VARCHAR(16) PRIMARY KEY,
    recruiter_name       VARCHAR(120) NOT NULL,
    region               VARCHAR(40)  NOT NULL,
    seniority            VARCHAR(20)  NOT NULL,
    target_monthly_roles INTEGER      NOT NULL
);

CREATE TABLE dim_requisitions (
    req_id          VARCHAR(16) PRIMARY KEY,
    role_title      VARCHAR(120)   NOT NULL,
    role_family     VARCHAR(40)    NOT NULL,
    seniority_level VARCHAR(20)    NOT NULL,
    department      VARCHAR(40)    NOT NULL,
    region          VARCHAR(40)    NOT NULL,
    recruiter_id    VARCHAR(16)    NOT NULL REFERENCES dim_recruiters(recruiter_id),
    opened_date     DATE           NOT NULL,
    closed_date     DATE,
    sla_target_days INTEGER        NOT NULL,
    budget_eur      NUMERIC(12, 2) NOT NULL,
    req_status      VARCHAR(20)    NOT NULL
);

CREATE TABLE fact_applications (
    application_id   VARCHAR(20) PRIMARY KEY,
    req_id           VARCHAR(16) NOT NULL REFERENCES dim_requisitions(req_id),
    candidate_id     VARCHAR(20) NOT NULL,
    source_channel   VARCHAR(40) NOT NULL,
    applied_date     DATE        NOT NULL,
    final_stage      VARCHAR(40) NOT NULL,
    outcome          VARCHAR(20) NOT NULL,
    rejection_reason VARCHAR(80)
);

CREATE TABLE fact_employees (
    employee_id            VARCHAR(16) PRIMARY KEY,
    application_id         VARCHAR(20) NOT NULL REFERENCES fact_applications(application_id),
    req_id                 VARCHAR(16) NOT NULL REFERENCES dim_requisitions(req_id),
    hire_date              DATE        NOT NULL,
    termination_date       DATE,
    attrition_type         VARCHAR(30),
    behavioral_profile     VARCHAR(40) NOT NULL,
    performance_rating_90d NUMERIC(3, 2)
);

CREATE TABLE fact_stage_events (
    event_id       VARCHAR(20) PRIMARY KEY,
    application_id VARCHAR(20) NOT NULL REFERENCES fact_applications(application_id),
    stage_name     VARCHAR(40) NOT NULL,
    stage_order    INTEGER     NOT NULL,
    entered_at     TIMESTAMP   NOT NULL,
    exited_at      TIMESTAMP,
    stage_passed   BOOLEAN     NOT NULL
);

-- PostgreSQL psql client-side load commands (uncomment when running via psql):
-- \copy dim_recruiters    FROM 'data/dim_recruiters.csv'    WITH (FORMAT csv, HEADER true);
-- \copy dim_requisitions  FROM 'data/dim_requisitions.csv'  WITH (FORMAT csv, HEADER true);
-- \copy fact_applications FROM 'data/fact_applications.csv' WITH (FORMAT csv, HEADER true);
-- \copy fact_employees    FROM 'data/fact_employees.csv'    WITH (FORMAT csv, HEADER true);
-- \copy fact_stage_events FROM 'data/fact_stage_events.csv' WITH (FORMAT csv, HEADER true);
