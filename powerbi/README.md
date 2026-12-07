# Power BI Phase 1 Report Specification

## Connection

Use Power BI Desktop's PostgreSQL connector in Import mode:

- Server: the values of `POSTGRES_HOST` and `POSTGRES_PORT` (local default
  `localhost:5432`).
- Database: `POSTGRES_DB` (local default `healthcare_revenue_cycle`).
- Credentials: the local environment values; never store them in Git.
- Data source privacy: Organizational for a controlled organizational source,
  or Private for a strictly local development database.

Import these `analytics` models:

- `reconciliation_summary`
- `data_quality_summary`
- `fct_unbilled_encounters`
- `fct_duplicate_claims`
- `fct_code_mismatches`
- `fct_incomplete_records`

## Claims Reconciliation page

Create cards for encounter-to-claim match rate, claim-to-transaction match rate,
total exceptions, potentially unbilled encounters, duplicate claim identifiers,
and code validation exceptions. Add an exception-count bar chart by exception
type and detail tables for unbilled, duplicate, and code-validation records.

Use the checked-in measures from `dax/reconciliation_measures.dax`. Match rates
must be formatted as percentages; counts must remain whole numbers.

## Data Quality page

Create cards from `data_quality_summary` for missing required fields, duplicate
identifiers, invalid reference codes, unknown code systems, and unavailable
reference versions. Use `fct_code_mismatches[service_at]` for a monthly trend
only after filtering out null dates. Use `fct_duplicate_claims[service_at]` for
duplicate trends and `fct_unbilled_encounters[encounter_start_at]` for unbilled
trends when rows exist. Do not create a synthetic date for missing values.

## Validation

Run `sql/validation/powerbi_phase1_validation.sql` against PostgreSQL and compare
each card with the corresponding SQL result. The Power BI filter context must be
cleared for total-level validation. Record the refresh time and applied filters.

The tracked PBIX must be saved only after both pages refresh successfully and
totals reconcile. Screenshots must be captured only after that validation; an
empty or disconnected report is not a deliverable.
