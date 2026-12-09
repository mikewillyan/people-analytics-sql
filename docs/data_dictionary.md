# Data Dictionary — People Analytics: Recruitment Funnel, Hiring SLA & Retention Cohorts

Relational schema representing an enterprise Applicant Tracking System (ATS) and Human Resources Information System (HRIS) across `2023–2025`.

---

## 1. Entity-Relationship Overview

- `dim_recruiters` (1) ──< `dim_requisitions` (N)
- `dim_requisitions` (1) ──< `fact_applications` (N)
- `fact_applications` (1) ──< `fact_stage_events` (N)
- `fact_applications` (1) ──< `fact_employees` (0..1)

---

## 2. Tables & Columns

### `dim_recruiters`
Recruiter roster with seniority, assigned region, and monthly workload capacity.

| Column | Type | Description |
| :--- | :--- | :--- |
| `recruiter_id` | VARCHAR (PK) | Unique recruiter ID (`REC-01` to `REC-25`) |
| `recruiter_name` | VARCHAR | Full name |
| `region` | VARCHAR | Primary hiring region (`Porto`, `Lisbon`, `Northeast BR`, `Southeast BR`, `Remote`) |
| `seniority` | VARCHAR | `Junior`, `Mid`, `Senior`, `Lead` |
| `target_monthly_roles` | INTEGER | Expected monthly requisition load |

### `dim_requisitions`
Open job requisitions with SLA targets and approved annual budget.

| Column | Type | Description |
| :--- | :--- | :--- |
| `req_id` | VARCHAR (PK) | Unique requisition ID (`REQ-0001`) |
| `role_title` | VARCHAR | Standardized role title |
| `role_family` | VARCHAR | `Engineering`, `Data & BI`, `Field Operations`, `Commercial`, `Corporate` |
| `seniority_level` | VARCHAR | `Junior`, `Mid`, `Senior` |
| `department` | VARCHAR | Hiring department |
| `region` | VARCHAR | Target location |
| `recruiter_id` | VARCHAR (FK) | Assigned recruiter (`dim_recruiters.recruiter_id`) |
| `opened_date` | DATE | Requisition open date |
| `closed_date` | DATE | Requisition close date (`NULL` if still open) |
| `sla_target_days` | INTEGER | Contracted SLA target in calendar days (`30`, `45`, or `60`) |
| `budget_eur` | DECIMAL(10,2) | Approved annual compensation budget (EUR) |
| `req_status` | VARCHAR | `Filled`, `Cancelled`, `Open` |

### `fact_applications`
Candidate applications linked to requisitions and sourcing channels.

| Column | Type | Description |
| :--- | :--- | :--- |
| `application_id` | VARCHAR (PK) | Unique application ID (`APP-000001`) |
| `req_id` | VARCHAR (FK) | Reference to `dim_requisitions.req_id` |
| `candidate_id` | VARCHAR | Candidate identifier |
| `source_channel` | VARCHAR | `LinkedIn`, `Referral`, `Tech Job Board`, `Direct Career Site`, `Agency` |
| `applied_date` | DATE | Application submission date |
| `final_stage` | VARCHAR | Furthest stage reached (`Sourced`, `Screening`, `HR Interview`, `Technical Interview`, `Offer`, `Hired`) |
| `outcome` | VARCHAR | `Hired`, `Rejected`, `Withdrawn`, `In Progress` |
| `rejection_reason` | VARCHAR | Standardized rejection/drop-off reason (`NULL` if hired/in progress) |

### `fact_stage_events`
Event-level audit log tracking every stage transition for funnel & bottleneck duration analysis.

| Column | Type | Description |
| :--- | :--- | :--- |
| `event_id` | VARCHAR (PK) | Unique stage event ID |
| `application_id` | VARCHAR (FK) | Reference to `fact_applications.application_id` |
| `stage_name` | VARCHAR | `Sourced`, `Screening`, `HR Interview`, `Technical Interview`, `Offer`, `Hired` |
| `stage_order` | INTEGER | Sequential stage index (`1` to `6`) |
| `entered_at` | TIMESTAMP | Timestamp when candidate entered the stage |
| `exited_at` | TIMESTAMP | Timestamp when candidate left the stage (`NULL` if terminal) |
| `stage_passed` | BOOLEAN | `TRUE` if candidate advanced to the next stage |

### `fact_employees`
Hired employees tracked for 3-, 6-, and 12-month retention cohort analysis.

| Column | Type | Description |
| :--- | :--- | :--- |
| `employee_id` | VARCHAR (PK) | Unique employee ID (`EMP-0001`) |
| `application_id` | VARCHAR (FK) | Originating application (`fact_applications.application_id`) |
| `req_id` | VARCHAR (FK) | Originating requisition |
| `hire_date` | DATE | Employee start date |
| `termination_date` | DATE | Exit date (`NULL` if still active) |
| `attrition_type` | VARCHAR | `Voluntary`, `Involuntary`, or `NULL` (active) |
| `behavioral_profile` | VARCHAR | Onboarding behavioral fit profile (`Analytical`, `Collaborative`, `Execution-Driven`, `Adaptive`) |
| `performance_rating_90d` | DECIMAL(3,1) | 90-day manager evaluation score (`1.0` to `5.0`) |
