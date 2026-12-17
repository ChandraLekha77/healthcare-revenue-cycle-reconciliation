# Project Release and Portfolio Evidence

## Release decision

Status as of 2026-12-17: **engineering implementation complete; operational and
Power BI release verification pending**.

The repository is suitable for publishing as an engineering work-in-progress
when the limitations below remain visible. It must not be presented as a fully
executed production pipeline or completed five-page Power BI deliverable until
the blocked release gates pass.

All patient, encounter, claim, payment, balance, and financial values in the
Synthea source are synthetic. They are not actual hospital records or real
financial performance.

## Final QA evidence

| Check | Actual result | Status |
| --- | --- | --- |
| Python compilation | Airflow, scripts, source modules, and tests compiled | Passed |
| Python tests | 20 passed, 3 skipped | Passed with database-dependent skips |
| Synthea source integrity | 8 files; 1,070,106 logical rows; 405,911,694 bytes | Passed |
| CMS source integrity | 3 ZIP archives; 32 members; 10,908,137 bytes | Passed |
| dbt project parse | dbt 1.12.8; 38 models; 233 declared tests; 11 sources | Passed |
| Standalone SQL parse | 6 SQL files; 21 PostgreSQL statements | Passed |
| Git object integrity | `git fsck --full --no-dangling` | Passed |
| Reachable-history secret scan | 21 commits; no token, private-key, AWS-key, or credential-bearing PostgreSQL URL patterns | Passed |
| Restricted/large source tracking | No `.env`, CSV, ZIP, PEM, or key files tracked; only source inventories are tracked | Passed |
| Full Airflow pipeline | Docker Linux engine unavailable | Blocked |
| Live dbt execution/tests | PostgreSQL unavailable because Docker and `.env` were unavailable | Blocked |
| Power BI report/screenshots | Power BI Desktop absent; tracked PBIX is zero bytes | Blocked |

The three skipped Python tests require a configured PostgreSQL integration
environment. Static dbt parsing confirms project structure and test declarations;
it does not substitute for executing those 233 tests against built relations.

## Release gates still required

1. Start Docker Desktop and create an ignored `.env` with non-placeholder local
   credentials.
2. Build and start PostgreSQL and Airflow.
3. Run `airflow dags test healthcare_revenue_cycle <logical-date>` and record
   each task state, ingestion reconciliation, dbt model output, and dbt test result.
4. Open Power BI Desktop, build/refresh the specified five pages, and reconcile
   every page to the checked-in SQL validation queries.
5. Save a nonempty `powerbi/dashboards/healthcare_revenue_cycle.pbix`.
6. Capture genuine screenshots only after successful refresh and reconciliation.
7. Repeat the history secret scan and review the final staged diff before release.

## Rules and formula review

- Encounter-to-claim matching uses claim appointment ID to encounter ID, with
  patient/provider/date checks used for validation rather than replacement keys.
- Claim-to-transaction matching uses the supported claim identifier and retains
  partial/multiple transaction states.
- Claim balance uses charges minus payments plus transfer-in minus transfer-out.
- Contractual and write-off amounts are never inferred from unsupported fields.
- Days in A/R is positive-balance-weighted age from service date to the maximum
  supported dataset date, not the current wall-clock date.
- Payer mix uses claim-primary-insurance-attributed payments and cannot prove the
  actual remitting entity.
- MPFS comparisons require compatible code, modifier, date, units, setting,
  charge-linked payment, and locality context; otherwise variance stays null.
- Revenue-leakage categories use precedence rules to avoid double counting and
  remain synthetic review indicators, not recoverable revenue claims.

Detailed rules remain in `RECONCILIATION_RULES.md` and `FINANCIAL_LOGIC.md`.

## Short demo walkthrough

1. Start with the architecture diagram and explain immutable source copies,
   tracked inventories, and environment-driven credentials.
2. Show the two Airflow ingestion branches converging on `dbt run` and `dbt test`.
3. Open one Synthea loader and one CMS loader to demonstrate bounded processing,
   transaction handling, lineage fields, and row-count reconciliation.
4. Walk through dbt staging, matching, core, reconciliation, and finance layers.
5. Demonstrate the documented encounter/claim keys and transaction sign rules.
6. Show tests that reconcile summaries and prevent leakage double counting.
7. Review the five Power BI page specifications, DAX measures, and SQL validation
   queries while explicitly stating that the PBIX remains a release gate.
8. Close with the limitations: synthetic financial data, missing contract and
   adjudication fields, version-sensitive references, and no production SLA.

## Portfolio summary

This project implements a local healthcare revenue-cycle data platform using
Python, Pandas, SQLAlchemy, PostgreSQL, dbt Core, Docker Compose, and Apache
Airflow. It preserves and validates version-pinned Synthea and CMS sources,
builds lineage-aware raw and analytical layers, reconciles encounters, claims,
transactions, codes, and financial balances, and exposes tested marts plus DAX
and SQL contracts for a five-page Power BI report. Unsupported clinical,
contractual, and financial conclusions remain explicit null/status outcomes.

## Resume bullet points

- Engineered bounded Pandas/SQLAlchemy ingestion for 8 Synthea CSV datasets and
  3 version-pinned CMS archives with checksums, lineage, transactional table
  replacement, and source-to-database row reconciliation.
- Designed a 38-model dbt Core project spanning staging, matching, core,
  reconciliation, and finance layers with 233 declared data tests and documented
  model grain, identifiers, relationships, and exception rules.
- Implemented healthcare revenue-cycle reconciliation for encounter-to-claim and
  claim-to-transaction relationships without relying on amount-only matching.
- Built documented synthetic financial models for transaction classification,
  claim balances, A/R aging, payer mix, payment speed, and controlled MPFS
  comparison readiness while preserving unsupported metrics as explicit nulls.
- Developed a Dockerized Airflow DAG with parallel source-validation/ingestion
  branches, ordered dbt execution, retries, timeouts, and failure logging; verified
  the dependency contract with unit tests.
- Authored DAX measures, five-page Power BI specifications, and PostgreSQL
  validation queries; the live PBIX and screenshots remain pending external-tool
  execution and are not represented as completed work.
