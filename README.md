# 📊 Job Market Skills Analyzer
**Which skills should I learn to get a job?** — an end-to-end data project with **dbt + DuckDB + Streamlit**, which also runs on **Snowflake**.

[![CI](../../actions/workflows/ci.yml/badge.svg)](../../actions/workflows/ci.yml)
[![Daily refresh](../../actions/workflows/daily_refresh.yml/badge.svg)](../../actions/workflows/daily_refresh.yml)

Two data sources, switchable in the dashboard:
- **🇸🇪 Real data** — ~2,700 live Data/IT job ads from Arbetsförmedlingen's Platsbanken
  (the open [JobTech API](https://jobtechdev.se)), refreshed automatically every morning.
- **🌍 Sample data** — 12,000 synthetic postings across 8 countries (India, Sweden, Norway,
  Denmark, Germany, Netherlands, UK, US) with salaries, for country and salary comparisons.

**📚 dbt docs (models, tests, lineage graph):** https://pujitha-pitta.github.io/job-market-skills-analyzer/dbt-docs/

| Your learning path | Jobs that match you |
|---|---|
| ![Learning path: pick what you know, get the next 3 skills to learn](docs/learning_path.png) | ![Jobs that match you: real Swedish ads ranked by how well your skills fit](docs/jobs_match.png) |

Job postings are loaded into a warehouse (DuckDB by default, Snowflake optional), cleaned and modelled with dbt, and every
skill mentioned in each job description is extracted. The result answers the
questions every student asks:

| Question | Where the answer lives |
|---|---|
| What skills do Data Engineer jobs ask for? | `mart_skill_demand` |
| Which skills pay more? | `mart_salary_by_skill` |
| What do **fresher** jobs need? | `mart_fresher_skills` |
| Is GenAI / dbt / Snowflake growing? | `mart_skill_trends` |
| If I learn SQL, what should I learn with it? | `mart_skill_pairs` |
| Which city has the most jobs and best pay? | `mart_city_overview` |
| How does Sweden compare with other countries? | Streamlit "Compare countries" |
| I know SQL + Excel — what next? | Streamlit "Your learning path" |
| Which real Swedish ads do I already match? Which skill unlocks the most? | Streamlit "Jobs that match you" (links to each ad) |
| What does the regex miss? | `ai_skill_gaps` (optional, Snowflake Cortex) |

---

## 🏗️ Architecture

```mermaid
flowchart LR
    J[JobTech API<br/>live Swedish ads] -->|fetch_jobtech.py| R[data/jobtech_sweden.csv]
    A[Sample generator<br/>data/job_postings.csv] -->|load| B[(DuckDB or Snowflake<br/>RAW.JOB_POSTINGS)]
    R -->|load| B
    B --> C[dbt staging<br/>clean, dedupe, parse]
    S[dbt seeds<br/>skills, city_mapping, countries] --> C
    E -.optional.-> X[Cortex AI<br/>ai_job_skills, ai_skill_gaps]
    C --> D[dbt intermediate<br/>skill extraction<br/>incremental]
    D --> E[dbt marts<br/>facts, dims, insights]
    E -->|marts.duckdb on GitHub Pages| F[Streamlit dashboard]
```

**Two warehouses, one dbt project.** The daily refresh and the live dashboard use DuckDB, which is free and
needs no account. The project was first built on Snowflake and still supports it: set `DBT_TARGET=snowflake`.
The few SQL functions that differ live in `macros/warehouse_functions.sql` (`adapter.dispatch`).

**dbt lineage:**
```
source: raw.job_postings ─┐
seed:   city_mapping ─────┴─► stg_job_postings ─┬─► int_job_skills (incremental) ─┐
seed:   skills ─────────────────────────────────┘                                  │
                                                stg_job_postings + int_job_skills ─► int_jobs_enriched
int_jobs_enriched ─► fct_job_postings ─► fct_job_skills, dim_skills
                                      └► mart_skill_demand, mart_salary_by_skill, mart_fresher_skills,
                                         mart_skill_trends, mart_skill_pairs, mart_city_overview
```

## 🧰 What this project demonstrates

| Skill | Where |
|---|---|
| Snowflake RBAC (roles, least privilege), warehouse cost control | `snowflake/01_setup.sql` |
| Internal stage, file format, `PUT` / `COPY INTO`, load metadata | `snowflake/02_load_raw_data.sql`, `ingestion/` |
| One dbt project on two databases with `adapter.dispatch` | `macros/warehouse_functions.sql`, `profiles.yml` |
| Layered dbt modelling (staging → intermediate → marts) | `dbt_project/models/` |
| Seeds as configurable reference data | `seeds/skills.csv`, `seeds/city_mapping.csv` |
| Custom macros (regex skill matching, salary parsing, role classification) | `dbt_project/macros/` |
| Incremental model (`merge` on Snowflake, `delete+insert` on DuckDB) | `int_job_skills.sql` |
| Data cleaning: dedupe with `QUALIFY`, mixed date formats, salaries in 6 currencies and many local formats (LPA, kr/mån, € p.a., £k …) | `stg_job_postings.sql` |
| Generic + singular data tests, a custom generic test | `*.yml`, `tests/` |
| dbt `grants` + `on-run-end` hooks | `dbt_project.yml` |
| Star schema (fact + bridge + dimension) | `marts/core/` |
| Analytics SQL: window functions, co-occurrence & lift, median salary premium | `marts/career/` |
| Interactive dashboard, safe parameter binding | `dashboard/streamlit_app.py` |
| REST API ingestion with paging, retries and rate limiting | `ingestion/fetch_jobtech.py` |
| Bilingual (Swedish + English) skill and role matching | `seeds/skills.csv`, `macros/classify_role.sql` |
| CI (full pipeline, all dbt tests, dashboard test) + scheduled daily refresh | `.github/workflows/`, `tests/` |
| LLM extraction inside the warehouse, compared with the regex | `models/marts/ai/` |

---

## 🚀 Setup

### 0. Prerequisites
**Python 3.10+**. No database account is needed.

### 1. Install Python packages
```powershell
cd job-market-skills-analyzer
python -m venv --without-pip .venv
python -m pip --python .\.venv\Scripts\python.exe install -r requirements.txt
```
> On this PC `ensurepip` is broken and Windows Application Control blocks the `dbt.exe` /
> `streamlit.exe` launchers, so this project runs everything through the venv's Python:
> `.\dbt <command>` inside `dbt_project\` (a small `dbt.cmd` shortcut) and
> `..\.venv\Scripts\python.exe run_dashboard.py` for the dashboard.

### 2. Run everything
```powershell
.\.venv\Scripts\python.exe run_pipeline.py     # sample data + live ads -> DuckDB -> dbt build (all tests)
cd dashboard
..\.venv\Scripts\python.exe run_dashboard.py   # opens http://localhost:8501
```
> DuckDB needs a native library that Windows Application Control blocks on some PCs ("An Application Control
> policy has blocked this file"). The GitHub Actions refresh and the live dashboard are not affected.

Useful dbt commands (inside `dbt_project\`):
```powershell
..\.venv\Scripts\python.exe run_dbt.py build --select stg_job_postings+                # one model and everything downstream
..\.venv\Scripts\python.exe run_dbt.py build --full-refresh --select int_job_skills+   # after editing seeds/skills.csv
..\.venv\Scripts\python.exe run_dbt.py docs generate
```

### 3. Optional: run it on Snowflake
1. Create an account (https://signup.snowflake.com). **The free trial lasts 30 days**; after that Snowflake
   refuses connections until you add billing.
2. In Snowsight, run [`snowflake/01_setup.sql`](snowflake/01_setup.sql) in a new SQL worksheet (run all).
3. Load and build, then open the dashboard on your account. Both ask for your login; nothing is saved:
```powershell
.\.venv\Scripts\python.exe run_pipeline.py --warehouse snowflake
cd dashboard
..\.venv\Scripts\python.exe run_dashboard.py --snowflake
```
For single dbt commands, set `$env:DBT_TARGET = "snowflake"` first.
> **Account identifier:** in Snowsight click your name (bottom-left) → *Connect a tool to Snowflake* → copy the **Account identifier** (looks like `ORGNAME-ACCOUNTNAME`).
> **MFA:** if password login is blocked, create a *Programmatic Access Token* (your profile → Settings → Authentication) and use it as the password.

Prefer clicking? Follow the manual steps in [`snowflake/02_load_raw_data.sql`](snowflake/02_load_raw_data.sql).
**Or host the dashboard inside Snowflake:** Snowsight → *Projects » Streamlit* → *+ Streamlit App* → database `JOB_MARKET_DB`, schema `MARTS`, warehouse `TRANSFORM_WH` → paste `streamlit_app.py` → Run. (Use role `TRANSFORMER`; add `altair` in *Packages* if asked.)

### 4. Explore with SQL
On Snowflake, run [`snowflake/03_explore_marts.sql`](snowflake/03_explore_marts.sql) for ready-made questions.

---

## 📁 Project structure
```
job-market-skills-analyzer/
├── data_generator/generate_job_postings.py   # realistic, messy sample data
├── data/job_postings.csv                     # generated file
├── ingestion/
│   ├── fetch_jobtech.py                      # live Swedish ads from the JobTech API
│   ├── load_to_duckdb.py                     # CSV -> DuckDB (default)
│   ├── export_marts.py                       # small file the live dashboard reads
│   └── load_to_snowflake.py                  # PUT + COPY INTO (optional)
├── run_pipeline.py                           # fetch + load + dbt build in one go
├── .github/workflows/                        # ci.yml, daily_refresh.yml
├── snowflake/
│   ├── 01_setup.sql                          # roles, warehouse, db, stage, raw table
│   ├── 02_load_raw_data.sql                  # manual load + checks
│   └── 03_explore_marts.sql                  # example analysis queries
├── dbt_project/
│   ├── dbt_project.yml  profiles.yml
│   ├── seeds/            skills.csv, city_mapping.csv, countries.csv
│   ├── macros/           classify_role, text_contains_skill, parse_salary_yearly, rollup_role_and_country, warehouse_functions, generate_schema_name
│   ├── models/
│   │   ├── staging/      stg_job_postings
│   │   ├── intermediate/ int_job_skills (incremental), int_jobs_enriched
│   │   └── marts/
│   │       ├── core/     fct_job_postings, fct_job_skills, dim_skills
│   │       ├── career/   mart_skill_demand, mart_salary_by_skill, mart_fresher_skills,
│   │       │             mart_skill_trends, mart_skill_pairs, mart_city_overview
│   │       └── ai/       ai_job_skills, ai_skill_gaps (optional, Cortex)
│   └── tests/            singular tests + generic/unique_combination
├── tests/dashboard_smoke_test.py             # opens the dashboard and checks it shows data
└── dashboard/streamlit_app.py
```

## 🇸🇪 About the real data
- Source: Arbetsförmedlingen's [JobSearch API](https://jobsearch.api.jobtechdev.se) — open data, no API key.
  `fetch_jobtech.py` takes the whole *Data/IT* occupation field, paging back in time with `published-before`
  (the API caps the offset at 2,000).
- Every real row has `data_source = 'Real'`; sample rows are `'Sample'`. All marts keep them apart, so
  real and synthetic numbers never mix.
- **Salaries:** Swedish ads almost never publish pay ("Lön enligt överenskommelse"), so real mode shows
  **official salaries from Statistics Sweden (SCB)** — median and 10th–90th percentiles per occupation
  (`seeds/scb_salaries.csv`, mapped to roles in `seeds/role_occupation.csv`, model `mart_official_salary`).
  SCB publishes yearly; refresh with `python ingestion/fetch_scb_salaries.py`. Skill salary premiums
  still need the sample data.
- Many ads are in Swedish, so the skill dictionary and role rules include Swedish wording
  (e.g. *maskininlärning*, *flytande svenska*, *systemutvecklare*).

## ⏰ GitHub: CI and daily refresh
1. Create an empty GitHub repo and push this folder (`.gitignore` keeps out `.venv`, `data/*.csv`,
   `target/` and the DuckDB files).
2. **CI** ([`ci.yml`](.github/workflows/ci.yml)) runs on every push: the full pipeline on DuckDB with all dbt tests,
   a dashboard test, and `dbt parse` for the Snowflake target.
3. **Daily refresh** ([`daily_refresh.yml`](.github/workflows/daily_refresh.yml)) runs the same pipeline every
   morning at 05:00 UTC (or on demand: *Actions → Daily refresh → Run workflow*).
4. No secrets are needed.
5. The same workflow publishes GitHub Pages (*Settings → Pages → Source: GitHub Actions*): the home page forwards to the live dashboard, the dbt docs are at `/dbt-docs/`,
   and the finished tables are at `/data/marts.duckdb`, which the dashboard re-reads every hour.

## 🤖 Optional: Cortex AI skill extraction
`models/marts/ai/` asks an LLM inside Snowflake (Cortex `AI_COMPLETE`, default `llama3.1-8b`) to list the
skills in the 300 newest real ads, then compares its answers with the regex dictionary:
```powershell
$env:DBT_TARGET = "snowflake"
cd dbt_project
..\.venv\Scripts\python.exe run_dbt.py build --select ai_job_skills+ --vars "{enable_cortex: true}"
```
```sql
select * from marts.ai_skill_gaps where not in_dictionary order by ads_mentioning desc;  -- skills to add to skills.csv
select * from marts.ai_skill_gaps where in_dictionary order by regex_agreement;         -- where the regex misses
```
Off by default: it costs a few credits per run, needs Cortex in your account's region
(or cross-region inference enabled), and **does not work on Snowflake free-trial accounts**
(AI functions are blocked until the account is upgraded). Change the model or sample size with
`--vars "{enable_cortex: true, cortex_model: 'mistral-large2', cortex_sample_size: 100}"`.

## 🌱 Ideas to extend
- **Snapshots (SCD2)**: keep ads after they close, to build longer trends.
- **Adzuna API** for real ads in other countries (free key required).
- **Masking policy** on company names for a "privacy" demo.
## 📝 Resume bullet points
- Built an end-to-end ELT pipeline with **dbt** on **DuckDB** and **Snowflake** that ingests ~2,700 live Swedish job ads daily from a public REST API, identifying in-demand skills and trends by role and city.
- Designed a layered dbt project (staging → intermediate → marts) with an **incremental** bilingual (Swedish/English) skill-extraction model, custom macros, and 70+ automated data tests.
- Automated the pipeline with **GitHub Actions** (full pipeline test on every push, scheduled daily refresh).
- Compared regex extraction with an LLM running in-warehouse (**Snowflake Cortex**) to find skills the dictionary missed.
- Delivered a **Streamlit** dashboard with a personalised learning path and "jobs you already match", linking to the real ads.
