<div align="right">
  <a href="./README.md">🇺🇸 English</a> | <strong>🇧🇷🇵🇹 Português</strong>
</div>

# People Analytics: Funil de Recrutamento, SLA de Contratação & Coortes de Retenção

**Projeto Avançado de SQL Analytics (PostgreSQL / DuckDB)** | `SQL (CTEs • Window Functions • Views • Coortes)` • `People Analytics`

---

## 1. Problema de Negócio

Times em crescimento nas áreas de Tecnologia e Operações enfrentam três gargalos interligados:
1. **Funil de Recrutamento Opaco:** falta de visibilidade etapa a etapa sobre onde candidatos qualificados são reprovados ou ficam travados.
2. **Desvios de SLA & Sobrecarga de Recrutadores:** sem acompanhamento padronizado entre ~25 recrutadores, áreas de alto volume estouram o prazo de contratação (*Time-to-Fill*) em vagas técnicas críticas.
3. **Turnover Precoce (Coortes de 3, 6 e 12 meses):** contratar rápido sem monitorar retenção pós-contratação e perfil comportamental gera rotatividade cara no primeiro ano.

Este projeto analisa **1.800 requisições**, **22.480 candidaturas**, **49.087 transições de etapa** e **1.455 contratações** (`2023–2025`) com **SQL Avançado** para diagnosticar gargalos, avaliar SLAs e mapear drivers de retenção.

---

## 2. Resumo Executivo & Achados via SQL

### 1. Funil de Recrutamento Ponta a Ponta
![Funil de Recrutamento Ponta a Ponta](./assets/chart_01_recruitment_funnel.png)
- **Achado:** De `22.480` candidatos triados, `1.455` (`6,5%`) foram contratados. A **Triagem** filtra `52,5%` dos inscritos (`47,5%` avançam), enquanto a **Entrevista Técnica** gera o maior atraso em *Data & BI* e *Engineering* (mediana de `9,0` dias na etapa vs. `5,0–6,0` dias nas demais), e candidatos via **Referral** chegam à etapa técnica em `27,99%` dos casos (vs. `17,63%–17,97%` em job boards/LinkedIn).
- **Ação Recomendada:** Padronizar *scorecards* de pré-triagem antes da Entrevista Técnica e expandir o programa de **Indicação (Referral)** para vagas de *Data & BI* e *Engineering*.

<details>
<summary>🔍 Ver Query SQL — Funil de Recrutamento & Conversão por Etapa</summary>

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

### 2. Aderência a SLA & Carga por Recrutador
![Aderência a SLA por Família de Cargo](./assets/chart_02_sla_adherence.png)
- **Achado:** *Commercial (Sales)* (`68,2%` de aderência ao SLA) e *Corporate* (`63,7%`) lideram o SLA, enquanto **Engineering (`29,3%`)** e **Data & BI (`30,9%`)** ficam muito abaixo da meta. A segmentação por quartis (`NTILE(4)`) mostra recrutadores do quartil superior gerenciando `130–194` vagas (`€4,7M–€6,8M` em orçamento) com `46%–52%` de aderência.
- **Ação Recomendada:** Rebalancear o limite de vagas abertas para recrutadores em `NTILE(4) = 1` e criar bancas técnicas dedicadas para *Engineering* e *Data & BI*.

<details>
<summary>🔍 Ver Query SQL — Aderência ao SLA por Família de Cargo</summary>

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

### 3. Coortes de Retenção (3, 6 e 12 Meses) & Perfil Comportamental
![Coortes Trimestrais de Retenção](./assets/chart_03_retention_cohorts.png)
- **Achado:** Nas coortes maduras (`2023–2024`), a **retenção em 3 meses** varia entre `88%–97%`, em **6 meses** entre `83%–92%` e em **12 meses** entre `76%–86%`. Por família de cargo, **Data & BI lidera a retenção em 12 meses (`84,50%`)**, enquanto **Field Operations tem a menor (`76,50%`)**. Contratações via *Referral* com perfil `Execution-Driven` (`89,47%` em 12m, nota `3,99` em 90d) e `Analytical` (`88,57%`, nota `3,88`) apresentam os melhores resultados.
- **Ação Recomendada:** Implementar *check-ins* estruturados de onboarding nos dias `60` e `120` para *Field Operations* e alinhar critérios de perfil comportamental já na entrevista de RH.

<details>
<summary>🔍 Ver Query SQL — Coortes de Retenção de 3, 6 e 12 Meses</summary>

```sql
WITH employee_tenure AS (
    SELECT
        e.employee_id,
        DATE_TRUNC('quarter', e.hire_date)::DATE                      AS hire_cohort_quarter,
        COALESCE(e.termination_date, DATE '2025-12-31') - e.hire_date AS tenure_days,
        DATE '2025-12-31' - e.hire_date                               AS observable_days
    FROM fact_employees e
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
ORDER BY hire_cohort_quarter;
```

</details>

---

## 3. Scripts de SQL Avançado

| Script SQL | Técnicas & Lógica de Negócio |
| :--- | :--- |
| [`01_funnel_and_bottlenecks.sql`](./sql/01_funnel_and_bottlenecks.sql) | **CTEs** encadeadas, `FIRST_VALUE()`, `LAG()` para conversão etapa a etapa, `PERCENTILE_CONT(0.5)` para mediana de tempo, `SUM() OVER (PARTITION BY ...)` |
| [`02_hiring_sla_and_recruiters.sql`](./sql/02_hiring_sla_and_recruiters.sql) | Cálculo de variância de SLA, **Scorecard 1-on-1 de Recrutadores**, quartis com `NTILE(4)`, ranking com `DENSE_RANK()` |
| [`03_retention_cohorts.sql`](./sql/03_retention_cohorts.sql) | **Coortes de 3, 6 e 12 meses** com elegibilidade temporal (`observable_days >= 90/180/365`), aritmética de datas e segmentação multidimensional |
| [`04_analytical_views.sql`](./sql/04_analytical_views.sql) | Views reutilizáveis para BI (`vw_recruitment_funnel_summary`, `vw_recruiter_sla_scorecard`, `vw_retention_cohort_matrix`) |

- **Dicionário de Dados:** [`docs/data_dictionary.md`](./docs/data_dictionary.md)
