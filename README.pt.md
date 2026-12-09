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

Este projeto modela **1.800 requisições**, **22.480 candidaturas**, **49.087 transições de etapa** e **1.455 contratações** (`2023–2025`) em uma camada analítica de **SQL Avançado** para diagnosticar gargalos, avaliar SLAs e mapear drivers de retenção.

---

## 2. Resumo Executivo & Achados via SQL

### 1. Funil Ponta a Ponta & Gargalo na Entrevista Técnica
![Funil de Recrutamento Ponta a Ponta](./assets/chart_01_recruitment_funnel.png)
- **Achado:** De `22.480` candidatos triados, `1.455` (`6,47%`) foram contratados. Enquanto a **Triagem** filtra `47,5%` dos inscritos, a **Entrevista Técnica** é o maior gargalo operacional em *Data & BI* e *Engineering*: o tempo mediano nessa etapa sobe para **`9,0` dias** (vs. `5,0–6,0` dias nas demais), e candidatos via **Referral** chegam à etapa técnica em `27,99%` dos casos (vs. `17,63%–17,97%` em job boards/LinkedIn).
- **Ação Recomendada:** Padronizar *scorecards* de pré-triagem antes da Entrevista Técnica e expandir o programa de **Indicação (Referral)** para vagas de *Data & BI* e *Engineering*.

### 2. Aderência a SLA & Carga por Recrutador
![Aderência a SLA por Família de Cargo](./assets/chart_02_sla_adherence.png)
- **Achado:** *Commercial (Sales)* (`68,2%` de aderência ao SLA, média `38d`) e *Corporate* (`63,7%`, média `40d`) lideram o SLA, enquanto **Engineering (`29,3%`, média `59d`)** e **Data & BI (`30,9%`, média `62d`)** ficam muito abaixo da meta. A segmentação por quartis (`NTILE(4)`) mostra recrutadores do quartil superior gerenciando `130–194` vagas (`€4,7M–€6,8M` em orçamento) com `46%–52%` de aderência.
- **Ação Recomendada:** Rebalancear o limite de vagas abertas para recrutadores em `NTILE(4) = 1` e criar bancas técnicas dedicadas para *Engineering* e *Data & BI*.

### 3. Coortes de Retenção (3, 6 e 12 Meses) & Perfil Comportamental
![Coortes Trimestrais de Retenção](./assets/chart_03_retention_cohorts.png)
- **Achado:** Nas coortes maduras (`2023–2024`), a **retenção em 3 meses** varia entre `88%–97%`, em **6 meses** entre `83%–92%` e em **12 meses** entre `76%–86%`. Por família de cargo, **Data & BI lidera a retenção em 12 meses (`84,50%`)**, enquanto **Field Operations tem a menor (`76,50%`)**. Contratações via *Referral* com perfil `Execution-Driven` (`89,47%` em 12m, nota `3,99` em 90d) e `Analytical` (`88,57%`, nota `3,88`) apresentam os melhores resultados.
- **Ação Recomendada:** Implementar *check-ins* estruturados de onboarding nos dias `60` e `120` para *Field Operations* e alinhar critérios de perfil comportamental já na entrevista de RH.

---

## 3. Técnicas de SQL Avançado Demonstradas

| Script SQL | Técnicas & Lógica de Negócio |
| :--- | :--- |
| [`01_schema.sql`](./sql/01_schema.sql) | DDL relacional normalizado (`PK`/`FK`) + índices compostos para consultas de funil, SLA e coortes |
| [`02_funnel_and_bottlenecks.sql`](./sql/02_funnel_and_bottlenecks.sql) | **CTEs** encadeadas, `FIRST_VALUE()`, `LAG()` para conversão etapa a etapa, `PERCENTILE_CONT(0.5)` para mediana de tempo, `SUM() OVER (PARTITION BY ...)` |
| [`03_hiring_sla_and_recruiters.sql`](./sql/03_hiring_sla_and_recruiters.sql) | Cálculo de variância de SLA, **Scorecard 1-on-1 de Recrutadores**, quartis com `NTILE(4)`, ranking com `DENSE_RANK()` |
| [`04_retention_cohorts.sql`](./sql/04_retention_cohorts.sql) | **Coortes de 3, 6 e 12 meses** com elegibilidade temporal (`observable_days >= 90/180/365`), aritmética de datas e segmentação multidimensional |
| [`05_analytical_views.sql`](./sql/05_analytical_views.sql) | Views reutilizáveis para BI (`vw_recruitment_funnel_summary`, `vw_recruiter_sla_scorecard`, `vw_retention_cohort_matrix`) |

- **Dicionário de Dados:** [`docs/data_dictionary.md`](./docs/data_dictionary.md)

---

## 4. Como Executar (DuckDB ou PostgreSQL)

Todos os scripts `.sql` são compatíveis com **PostgreSQL** e **DuckDB**. Para carregar os CSVs de `data/` no DuckDB e executar as análises:

```sql
-- Execute 01_schema.sql e carregue data/*.csv:
INSERT INTO dim_recruiters    SELECT * FROM read_csv_auto('data/dim_recruiters.csv', header=true);
INSERT INTO dim_requisitions  SELECT * FROM read_csv_auto('data/dim_requisitions.csv', header=true);
INSERT INTO fact_applications SELECT * FROM read_csv_auto('data/fact_applications.csv', header=true);
INSERT INTO fact_stage_events SELECT * FROM read_csv_auto('data/fact_stage_events.csv', header=true);
INSERT INTO fact_employees    SELECT * FROM read_csv_auto('data/fact_employees.csv', header=true);
```
