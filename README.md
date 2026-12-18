# Healthcare Revenue Cycle Reconciliation

Production-oriented data engineering project for reconciling synthetic Synthea
healthcare encounters, claims, and payments with supporting public reference
data. Synthea financial fields are synthetic and must not be interpreted as
actual hospital financial performance.

## Release status

The ingestion, reconciliation, financial-modeling, dbt, validation-query, and
Airflow orchestration code is implemented and statically validated. The final
2026-12-17 QA run passed Python tests, source integrity checks, dbt parsing, SQL
parsing, Git integrity, and history secret scanning.

The project is **not yet a fully verified Power BI release**: Docker Desktop was
not running, `.env` was intentionally absent, Power BI Desktop was not installed,
and the tracked PBIX is empty. Consequently, the end-to-end Airflow run, live dbt
tests against PostgreSQL, five-page report refresh, and genuine screenshots are
still release gates. See [PROJECT_RELEASE.md](docs/PROJECT_RELEASE.md) for the
evidence and exact blockers.

## Project delivery milestones

Status reflects repository evidence and the final QA environment. `Implemented`
means the engineering artifacts exist and passed applicable offline validation;
it does not replace a fresh database or Power BI release run.

| Milestone | Planned delivery | Current status | Evidence or remaining gate |
| --- | --- | --- | --- |
| End of Week 1 | Repository structure, environment foundation, source acquisition, and requirements | **Complete** | Version-pinned Synthea/CMS inventories, Docker/PostgreSQL configuration, BRD, KPI definitions, source mapping, and architecture documentation are tracked. |
| End of Week 2 | Raw Synthea/CMS ingestion, dbt configuration, staging, and tested core models | **Implemented; live rerun pending** | Streaming ingestion, 8 staging models, core dimensions/facts, dbt sources, and tests are present. The final QA machine had no running PostgreSQL instance. |
| End of Week 3 | Encounter/claim/payment reconciliation, exception reporting, and initial Power BI pages | **Analytics complete; report pending** | Reconciliation and exception models, DAX, page specifications, and SQL validation queries are present. The PBIX remains empty and must not be presented as a completed report. |
| End of Week 4 | Financial KPIs, A/R aging, fee-schedule comparison, and revenue leakage | **Implemented; live rerun pending** | Financial models and reconciliation controls are present and dbt parsing passed. Live PostgreSQL execution remains a release gate. |
| End of Week 5 | Five-page Power BI report, Airflow, end-to-end validation, screenshots, README, and portfolio release | **Partially complete** | Airflow DAG, Docker services, documentation, QA report, demo, and portfolio material are complete. End-to-end DAG execution, nonempty five-page PBIX, SQL-to-visual reconciliation, and genuine screenshots remain blocked. |

### Release completion checklist

- [x] Repository architecture and environment templates
- [x] Version-pinned Synthea and CMS acquisition/validation
- [x] Transactional raw ingestion with row-count reconciliation
- [x] dbt staging, core, reconciliation, and finance model definitions
- [x] Airflow orchestration code, retries, logging, and dependency tests
- [x] DAX measures, dashboard specifications, and SQL validation packs
- [x] Final QA evidence, demo walkthrough, portfolio summary, and resume bullets
- [ ] Successful full Airflow run against PostgreSQL
- [ ] Successful execution of all dbt data tests against built relations
- [ ] Refreshed and reconciled five-page Power BI report
- [ ] Genuine screenshots captured from the validated report

## README navigation

- [Architecture](#architecture-at-a-glance)
- [Prerequisites](#prerequisites)
- [Quick start](#quick-start)
- [Data sources](#data-sources)
- [Analytics and dashboard scope](#analytical-and-dashboard-scope)
- [Verified findings and limitations](#verified-findings-and-limitations)
- [Detailed implementation guide](#detailed-implementation-guide)
- [Final QA and portfolio evidence](docs/PROJECT_RELEASE.md)

## Architecture at a glance

```mermaid
flowchart LR
    S[Synthea CSVs] --> V[Python validation and ingestion]
    C[CMS references] --> V
    A[Airflow DAG] --> V
    V --> R[(PostgreSQL raw)]
    R --> D[dbt staging, intermediate and core]
    D --> Q[dbt reconciliation and finance tests]
    Q --> M[(Analytics marts)]
    M --> P[Power BI semantic/report specification]
    M --> X[SQL validation queries]
```

Airflow validates both source families, ingests them independently, waits for
both branches, runs all dbt models, and then runs dbt tests. PostgreSQL separates
`raw`, `staging`, and `analytics` schemas. Full component details are in
[system_architecture.md](docs/architecture/system_architecture.md).

## Prerequisites

- Docker Desktop with the Linux engine running and Docker Compose available.
- Python 3.11 or later.
- Power BI Desktop for producing and validating the five-page PBIX.
- Approximately 1 GB of local working space for sources, images, database data,
  logs, and build artifacts.
- A local ignored `.env` copied from `.env.example`; never commit real secrets.

## Quick start

```powershell
Copy-Item .env.example .env
# Replace every placeholder credential in .env first.
python -m pip install -r requirements.txt
docker compose build airflow-init airflow-webserver airflow-scheduler
docker compose up airflow-init
docker compose up -d postgres airflow-webserver airflow-scheduler
docker compose exec airflow-scheduler `
    airflow dags trigger healthcare_revenue_cycle
```

For a direct run without Airflow, load both source families and build dbt:

```powershell
python scripts/load_raw_data.py
python scripts/load_cms_data.py
dbt build --project-dir dbt --profiles-dir dbt
```

## Data sources

| Source | Project use | Release boundary |
| --- | --- | --- |
| Official Synthea November 2021 CSV sample | Patients, encounters, procedures, medications, conditions, claims, transactions, and payers | Fully synthetic; never actual patients or hospital financial results |
| CMS FY 2027 ICD-10-CM | Diagnosis-code reference | Version/effective-date aware; unknown applicability is not labelled invalid |
| CMS October 2026 HCPCS Level II | Procedure-code reference | Does not provide a comprehensive licensed CPT dataset |
| CMS RVU26D MPFS | National Medicare RVU reference inputs | Not a payer contract or automatic underpayment benchmark |

Raw CSV/ZIP files are ignored by Git. Tracked inventories preserve provenance,
hashes, sizes, versions, and source row/member counts.

## Analytical and dashboard scope

The analytics layer covers supported encounter-to-claim and claim-to-transaction
matching, exception detection, data quality, financial transaction classification,
claim balances, A/R aging, payer mix/performance, and controlled fee-reference
comparison readiness.

The Power BI specification defines five pages:

1. Executive Summary
2. Claims Reconciliation
3. Payer Performance
4. A/R Aging
5. Data Quality

The DAX measures and SQL validation packs are tracked, but those pages are not
claimed as delivered until a nonempty PBIX refreshes successfully and its cards,
filters, and detail totals reconcile to PostgreSQL.

## Verified findings and limitations

- The pinned sources validate as 8 Synthea files containing 1,070,106 logical
  rows and 3 CMS archives containing 32 members.
- The dbt manifest contains 38 models, 233 declared tests, and 11 sources.
- Matching uses documented source identifiers, never amount equality alone.
- Contractual adjustments, denial amounts, write-offs, and final adjudication
  fields are unavailable; unsupported KPIs remain null with explicit statuses.
- CMS MPFS values are reference inputs, not contractual allowed amounts.
- All financial values and findings derived from Synthea are synthetic and do
  not represent actual hospital revenue, collections, A/R, leakage, or payer
  performance.

## Detailed implementation guide

The following sections preserve the day-by-day implementation and validation
commands. Use the Quick start for a normal run; use this guide when inspecting a
specific layer or reproducing an individual milestone. Credentials remain
environment-driven, raw sources remain unchanged, matching uses supported
identifiers rather than amount equality, and unsupported contractual or coding
conclusions remain explicit unknowns.

## Day 2: local PostgreSQL

### Prerequisites

- Docker Desktop with Docker Compose
- Python 3.11 or later

### Configure the environment

Copy the environment template and replace the password with a strong local-only
value. The `.env` file is ignored by Git and must never be committed.

```powershell
Copy-Item .env.example .env
```

All database settings are supplied through environment variables. Docker
Compose reads `.env` automatically. Python processes must have the same values
in their environment; one local option is:

```powershell
Get-Content .env | ForEach-Object {
    if ($_ -and -not $_.StartsWith('#')) {
        $name, $value = $_ -split '=', 2
        [Environment]::SetEnvironmentVariable($name, $value, 'Process')
    }
}
```

### Start and verify PostgreSQL

```powershell
docker compose up -d postgres
docker compose ps
docker compose exec postgres psql -U $env:POSTGRES_USER `
    -d $env:POSTGRES_DB -c "\dn"
```

On first initialization, PostgreSQL creates the database named by
`POSTGRES_DB` and the `raw`, `staging`, and `analytics` schemas. The named
Docker volume preserves data across ordinary container restarts.

Verify the application connection from Python:

```powershell
python -c "from src.database import create_database_engine, verify_database_connection; engine = create_database_engine(); print(verify_database_connection(engine)); engine.dispose()"
```

### Stop PostgreSQL

Stop containers while preserving the database volume:

```powershell
docker compose down
```

To restart the existing database:

```powershell
docker compose up -d postgres
```

Removing the named volume permanently deletes the local database and causes the
initialization SQL to run again on the next startup. Use this only when a full
local reset is intentional:

```powershell
docker compose down --volumes
```

## Day 3: acquire official Synthea CSV data

Download the pinned official November 2021 Synthea CSV sample, extract only the
eight project source tables, validate them, and create a data inventory:

```powershell
python scripts/download_synthea_data.py
```

Revalidate the local raw files without downloading them again:

```powershell
python scripts/validate_source_files.py
```

The raw CSVs remain byte-for-byte copies of the official archive and are ignored
by Git. See `data/README.md` for source provenance and validation details.

## Day 4: acquire and explore CMS reference data

Download the version-pinned CMS ICD-10-CM, HCPCS Level II, and Medicare
Physician Fee Schedule archives that were effective on November 23, 2026:

```powershell
python scripts/download_cms_data.py
```

Validate the local archives without downloading them again:

```powershell
python scripts/download_cms_data.py --validate-only
```

Install the notebook dependencies and execute the source exploration:

```powershell
python -m pip install -r requirements.txt
python -m nbconvert --to notebook --execute --inplace `
    notebooks/01_data_exploration.ipynb
```

The executed notebook documents each source's columns, code fields, formats,
effective-date fields, schema differences, CPT licensing limitation, and MPFS
interpretation limitation. The original CMS ZIP files remain unchanged and are
ignored by Git.

## Day 6: ingest raw Synthea data

Start PostgreSQL and load the environment variables as described in Day 2, then
run the streaming raw ingestion from the repository root:

```powershell
python scripts/load_raw_data.py
```

The command validates each CSV, loads it into the corresponding table in the
`raw` schema, and prints source and database row counts. A table is replaced
only after its new load reconciles successfully. Any mismatch or load failure
returns a nonzero exit code. Source values are ingested as text, blank fields
become SQL `NULL`, and data typing is deferred to staging so raw ingestion does
not silently change identifiers, codes, dates, or synthetic amounts.

The raw tables are `patients`, `encounters`, `procedures`, `medications`,
`conditions`, `claims`, `claims_transactions`, and `payers`. Each includes the
lineage columns `_source_filename`, `_source_row_number`, `_load_id`, and
`_loaded_at_utc`. The source CSV files are read only and remain unchanged.

## Day 7: ingest CMS reference data

With PostgreSQL running and the Day 2 environment variables loaded, ingest the
three pinned CMS archives:

```powershell
python scripts/load_cms_data.py
```

The command creates and reconciles `raw.cms_icd10cm_fy2027`,
`raw.cms_hcpcs_2026_q4`, and `raw.cms_mpfs_rvu26d`. Each table is replaced only
after its new load succeeds and its parsed row count matches PostgreSQL.

Source-specific transformations are intentionally limited:

- ICD-10-CM code and description are split from the headerless fixed-width code
  file; `raw_record` retains the complete original record.
- All 48 HCPCS workbook fields are retained with normalized column names. Field
  values, including source code padding and source-level date strings, are not
  semantically converted in the raw layer.
- The MPFS non-QPP CSV's ten published header rows are skipped and its 32 data
  fields receive stable names from the CMS record layout. Values remain text.

All tables include source archive, member, row number, dataset version,
archive-level effective dates, load ID, and UTC load timestamp. The CMS MPFS
RVUs, indicators, and conversion factor are Medicare reference inputs only;
they are not payer-specific contractual allowed amounts and must not be used as
underpayment evidence without an applicable contract and approved methodology.

## Day 8: configure dbt Core

Install the project dependencies, including dbt Core and the PostgreSQL adapter:

```powershell
python -m pip install -r requirements.txt
```

The tracked `dbt/profiles.yml` contains environment-variable references only;
it does not contain private credentials. Configure the ignored repository-root
`.env` as described in Day 2, then load those values into the current shell:

```powershell
Get-Content .env | ForEach-Object {
    if ($_ -and -not $_.StartsWith('#')) {
        $name, $value = $_ -split '=', 2
        [Environment]::SetEnvironmentVariable($name, $value, 'Process')
    }
}
```

Start PostgreSQL and validate the dbt configuration and connection:

```powershell
docker compose up -d postgres
dbt debug --project-dir dbt --profiles-dir dbt
dbt compile --project-dir dbt --profiles-dir dbt
```

The profile reads `POSTGRES_HOST`, `POSTGRES_PORT`, `POSTGRES_DB`,
`POSTGRES_USER`, and `POSTGRES_PASSWORD`; `DBT_TARGET` and `DBT_THREADS` are
optional. Never put actual credentials in `dbt/profiles.yml` or commit `.env`.

The `raw_synthea` and `raw_cms` sources point to the PostgreSQL `raw` schema.
Staging models are configured as views in `staging`; intermediate models are
ephemeral; and core, reconciliation, and finance models are configured as
tables in `analytics`. The schema-name macro prevents dbt from prefixing these
approved schema names with the target schema. Existing empty SQL model files
remain placeholders and are intentionally not implemented as part of Day 8.

## Day 9: run Synthea staging transformations

After the Day 6 raw load is reconciled and PostgreSQL is running, execute and
test only the staging layer:

```powershell
dbt run --select staging --project-dir dbt --profiles-dir dbt
dbt test --select staging --project-dir dbt --profiles-dir dbt
```

Compare raw and staging counts using the checked-in validation query:

```powershell
Get-Content sql/validation/staging_reconciliation.sql -Raw |
    docker compose exec -T postgres psql -U $env:POSTGRES_USER `
        -d $env:POSTGRES_DB -f -
```

Inspect representative typed values and their raw counterparts:

```powershell
docker compose exec postgres psql -U $env:POSTGRES_USER `
    -d $env:POSTGRES_DB -c "SELECT * FROM staging.stg_patients LIMIT 5;"

docker compose exec postgres psql -U $env:POSTGRES_USER `
    -d $env:POSTGRES_DB -c "SELECT * FROM staging.stg_claims_transactions LIMIT 5;"
```

Staging views trim text, convert blanks to `NULL`, normalize codes to uppercase,
and safely type dates, timestamps, integers, and numerics. Invalid typed values
remain diagnosable through the corresponding `_raw` value and source lineage.
Duplicate rules and the staging dictionary are documented in
`docs/DATA_DICTIONARY.md`. No staging rule infers a diagnosis/procedure code
system or a contractual reimbursement amount.

## Day 10: build and test core analytical models

After PostgreSQL is running and the staging models have passed their tests, run
the core models and their upstream dependencies:

```powershell
dbt build --select +path:models/core --project-dir dbt --profiles-dir dbt
```

Run only the tests defined on the core models when diagnosing a failure:

```powershell
dbt test --select path:models/core --project-dir dbt --profiles-dir dbt
```

The core layer contains patient, payer, and observed-procedure dimensions plus
encounter, claim, and claim-transaction facts. Model grains, primary identifiers,
supported relationships, procedure-description conflicts, and deliberately
excluded joins are documented in `docs/DATA_MODEL.md`. The build does not infer
an encounter-to-claim relationship or a transaction-to-procedure relationship.

## Days 11 and 12: run matching reconciliation

After the staging and core models have built successfully, build the matching
models and the potentially-unbilled review table:

```powershell
dbt build --select int_encounter_claim_matching int_claim_payment_matching `
    fct_unbilled_encounters matching_classification_consistency `
    --project-dir dbt --profiles-dir dbt
```

Inspect the encounter match counts and denominator:

```powershell
docker compose exec postgres psql -U $env:POSTGRES_USER `
    -d $env:POSTGRES_DB -c "SELECT encounter_claim_match_status, COUNT(*) FROM analytics.int_encounter_claim_matching GROUP BY 1 ORDER BY 1;"
```

Inspect claim transaction and payment-activity classifications:

```powershell
docker compose exec postgres psql -U $env:POSTGRES_USER `
    -d $env:POSTGRES_DB -c "SELECT payment_matching_status, COUNT(*) FROM analytics.int_claim_payment_matching GROUP BY 1 ORDER BY 1;"
```

The encounter rule uses appointment-to-encounter identifier equality with a
patient guard. Claim transactions use only the direct claim identifier. Payment
activity is never labelled fully paid without contractual and adjudication data.
Complete rules and limitations are in `docs/RECONCILIATION_RULES.md`.

## Days 13 and 14: detect and summarize reconciliation exceptions

With PostgreSQL running and the upstream models built, execute the exception,
summary, and consistency-test models:

```powershell
dbt build --select int_claim_code_validation fct_unbilled_encounters `
    fct_duplicate_claims fct_code_mismatches fct_incomplete_records `
    fct_reconciliation_exceptions reconciliation_summary data_quality_summary `
    reconciliation_summary_consistency data_quality_summary_consistency `
    --project-dir dbt --profiles-dir dbt
```

Inspect the resulting summary rows:

```powershell
docker compose exec postgres psql -U $env:POSTGRES_USER `
    -d $env:POSTGRES_DB -c "SELECT * FROM analytics.reconciliation_summary ORDER BY metric_category, metric_name;"

docker compose exec postgres psql -U $env:POSTGRES_USER `
    -d $env:POSTGRES_DB -c "SELECT * FROM analytics.data_quality_summary ORDER BY metric_name;"
```

The code model never labels an unmatched reference value invalid unless the
source code system and applicable reference version are known. The current
extract lacks that code-system declaration, so unknown-system and unavailable-
reference outcomes remain explicit review categories. Detailed definitions and
limitations are in `docs/RECONCILIATION_RULES.md`.

## Day 15: build and validate the Phase 1 Power BI report

Build all Phase 1 analytical models, then run the SQL totals used to validate
Power BI:

```powershell
dbt build --select reconciliation --project-dir dbt --profiles-dir dbt

Get-Content sql/validation/powerbi_phase1_validation.sql -Raw |
    docker compose exec -T postgres psql -U $env:POSTGRES_USER `
        -d $env:POSTGRES_DB -f -
```

Connect Power BI Desktop to the PostgreSQL `analytics` schema and follow
`powerbi/README.md` for required tables, pages, measures, filters, and total
validation. Save the PBIX and capture screenshots only after refresh and SQL
reconciliation succeed.

## Day 16: build financial transactions and claim balances

Build the transaction-grain financial classification, claim-grain balance model,
and their tests:

```powershell
dbt build --select fct_financial_transactions fct_accounts_receivable `
    financial_reconciliation_tests --project-dir dbt --profiles-dir dbt
```

The calculated balance uses charges as positive, payments as negative,
transfer-in as positive, and transfer-out as negative. The selected source does
not support contractual-adjustment, other-adjustment, or write-off categories;
they are not inferred. Rules, tolerance, exception statuses, and source-profile
limitations are documented in `docs/FINANCIAL_LOGIC.md`.

## Day 17: build documented financial KPIs

Build the A/R aging, financial KPI, payer-mix, and consistency-test models:

```powershell
dbt build --select fct_ar_aging mart_financial_kpis mart_payer_mix `
    financial_kpi_consistency --project-dir dbt --profiles-dir dbt
```

`mart_financial_kpis` exposes each value with its numerator, denominator,
availability status, unit, and data-driven as-of date. Gross charges, observed
payments, a noncontractual gross collection rate, and positive-balance-weighted
days in A/R are calculated where inputs exist. Standard net collection, denial,
and write-off rates remain null when their required source fields are absent.
Payer mix uses claim-primary-insurance-attributed payments and retains unmatched
identifiers as an explicit category. Full formulas and limitations are in
`docs/FINANCIAL_LOGIC.md`.

## Day 18: build accounts-receivable aging

Build the claim-level aging model, payer/bucket aggregate, and reconciliation
test:

```powershell
dbt build --select fct_ar_aging mart_ar_aging_by_payer `
    ar_aging_reconciliation --project-dir dbt --profiles-dir dbt
```

Balances are aged from claim service date to the maximum supported service or
transaction date in the dataset. Only calculated balances greater than `0.01`
with a usable service date enter `0_30`, `31_60`, `61_90`, or `90_plus`.
Zero and negative balances remain available at claim grain but contribute zero
to eligible A/R. The aggregation uses the claim primary-insurance identifier,
retains unmatched payer values explicitly, and is tested against the eligible
claim-level balance population.

## Days 19 and 20: compare MPFS references and reconcile leakage

Build the prepared MPFS reference, charge-line comparison, claim reconciliation,
revenue-leakage, and control models:

```powershell
dbt build --select int_mpfs_fee_schedule fct_underpayments `
    fct_claim_reconciliation fct_revenue_leakage `
    financial_reconciliation_tests revenue_leakage_no_double_count `
    --project-dir dbt --profiles-dir dbt
```

The MPFS model emits a variance only when code, modifier, date, units, facility
setting, charge-linked payment, and locality are comparable. The current source
supports no valid comparisons, so expected payment and contractual underpayment
amounts are not fabricated.

Financial reconciliation uses charges minus payments plus transfer-in minus
transfer-out. Revenue leakage includes only non-overlapping, amount-bearing
unmatched encounters and positive unpaid or partially-paid claim balances.
Denial, write-off, MPFS variance, duplicate, and code-quality amounts are
excluded where no defensible source amount exists. Full rules are documented in
`docs/FINANCIAL_LOGIC.md`.

## Day 21: build the Executive Summary dashboard

Build the portfolio KPIs and monthly payer trend model:

```powershell
dbt build --select mart_financial_kpis mart_executive_financial_trends `
    executive_financial_trend_consistency `
    --project-dir dbt --profiles-dir dbt
```

Validate the Power BI cards and unfiltered trend totals with:

```powershell
Get-Content sql/validation/powerbi_executive_summary_validation.sql -Raw |
    docker compose exec -T postgres psql -U $env:POSTGRES_USER `
        -d $env:POSTGRES_DB -f -
```

Follow `powerbi/README.md` for the Executive Summary layout, measures, trend
visuals, slicers, interaction behavior, unavailable-value display rules, and
SQL reconciliation procedure. Net collection rate and days in A/R must remain
blank with their availability statuses when required inputs are absent; they
must not be displayed as zero.

## Day 22: build the Payer Performance dashboard

Build the payer-level dashboard mart and its reconciliation test:

```powershell
dbt build --select mart_payer_performance payer_performance_consistency `
    --project-dir dbt --profiles-dir dbt
```

Validate unfiltered portfolio totals and payer-level Power BI values with:

```powershell
Get-Content sql/validation/powerbi_payer_performance_validation.sql -Raw |
    docker compose exec -T postgres psql -U $env:POSTGRES_USER `
        -d $env:POSTGRES_DB -f -
```

Follow `powerbi/README.md` for the page layout, payer slicer, measures, status
display rules, and SQL reconciliation steps. Payment speed is a service-to-first-
positive-payment proxy. Fee-schedule variances and denials remain blank with
explicit availability statuses when source prerequisites are unsupported.

## Day 23: build A/R Aging and integrate the report

Build the claim-grain A/R dashboard model and reconciliation test:

```powershell
dbt build --select mart_ar_aging_detail ar_dashboard_consistency `
    --project-dir dbt --profiles-dir dbt
```

Validate card, bucket, payer, department, and provider totals with:

```powershell
Get-Content sql/validation/powerbi_ar_aging_validation.sql -Raw |
    docker compose exec -T postgres psql -U $env:POSTGRES_USER `
        -d $env:POSTGRES_DB -f -
```

Follow `powerbi/README.md` to create the four-bucket A/R page and integrate the
Executive Summary, Claims Reconciliation, Payer Performance, A/R Aging, and Data
Quality pages. Save the PBIX only after all five pages refresh and their totals
and representative filter selections reconcile to SQL.

## Day 24: run the pipeline with Airflow

Create the local environment file once and replace every placeholder password.
The password embedded in `AIRFLOW_DATABASE_SQL_ALCHEMY_CONN` must be URL-encoded
and must match the PostgreSQL credentials. Never commit `.env`.

```powershell
Copy-Item .env.example .env
```

Build the pinned Airflow image and initialize its metadata tables and admin user:

```powershell
docker compose build airflow-init airflow-webserver airflow-scheduler
docker compose up airflow-init
```

Start PostgreSQL, the Airflow webserver, and scheduler:

```powershell
docker compose up -d postgres airflow-webserver airflow-scheduler
docker compose ps
docker compose exec airflow-scheduler airflow dags list-import-errors
```

Open `http://localhost:8080`, sign in with the local values from `.env`, unpause
`healthcare_revenue_cycle`, and trigger it. The equivalent CLI trigger is:

```powershell
docker compose exec airflow-scheduler `
    airflow dags unpause healthcare_revenue_cycle
docker compose exec airflow-scheduler `
    airflow dags trigger healthcare_revenue_cycle
docker compose exec airflow-scheduler `
    airflow dags list-runs -d healthcare_revenue_cycle
```

The DAG validates and ingests the preserved Synthea and CMS sources in two
branches. Both ingestion tasks must succeed before `dbt run`; `dbt test` runs
only after every model finishes successfully. Each task uses fail-fast shell
execution, two exponential-backoff retries, a three-hour timeout, and task-level
Airflow logs. Source/database row-count reconciliation is written to ingestion
logs, while dbt test failures are visible through the final task and Airflow UI.

For a synchronous local end-to-end test, run:

```powershell
docker compose exec airflow-scheduler `
    airflow dags test healthcare_revenue_cycle 2026-12-16
```

Inspect task logs in the UI or under the `airflow_logs` Docker volume. Stop the
services without deleting database or log volumes:

```powershell
docker compose down
```
