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
- `mart_financial_kpis`
- `mart_executive_financial_trends`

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

## Executive Summary page

Create a page named `Executive Summary` with these portfolio-level cards:

| Card | DAX measure | Display rule |
| --- | --- | --- |
| Gross Charges | `Executive Gross Charges` | Currency |
| Net Collections | `Executive Net Collections` | Currency; subtitle must say observed synthetic payment components |
| Net Collection Rate | `Executive Net Collection Rate` | Percentage when available; otherwise blank with the status measure visible |
| Days in A/R | `Executive Days In AR` | Decimal days when available; otherwise blank with the status measure visible |

Do not replace unavailable KPI values with zero. Display
`Executive Net Collection Rate Status`, `Executive Days In AR Status`, and
`Executive Data As Of` near the cards so consumers can distinguish missing
prerequisites from a true zero.

Add a monthly line or clustered-column chart from
`mart_executive_financial_trends` using `reporting_month` on the axis and
`Trend Gross Charges` plus `Trend Net Collections` as values. Add a payer bar
chart using `payer_name` and the same amount measures. The trend table uses
transaction month and claim primary-insurance attribution; unmatched identifiers
remain explicit.

Apply `is_latest_36_months = TRUE` as the default page filter so the monthly
visual remains readable across the 1912–2021 synthetic history. Users may clear
that filter or narrow the date slicer for historical analysis. Do not use the
current wall-clock date to define the window; `latest_reporting_month` is derived
from the dataset.

Add slicers for `reporting_month` and `payer_name`. These slicers apply to trend
visuals. The four KPI cards are portfolio snapshot values from
`mart_financial_kpis` and should not misleadingly respond to payer or transaction-
month filters. Configure visual interactions accordingly.

Recommended layout:

```text
Executive Summary                                   Data As Of
[Gross Charges] [Net Collections] [Net Rate] [Days in A/R]
[Net-rate status]                     [Days-in-A/R status]
[Monthly Charges and Collections trend                       ]
[Payer financial mix                 ] [Month] [Payer slicers]
```

Use the measures in `dax/financial_measures.dax`. The synthetic-data disclaimer
must remain visible on the page.

## Validation

Run `sql/validation/powerbi_phase1_validation.sql` against PostgreSQL and compare
each card with the corresponding SQL result. The Power BI filter context must be
cleared for total-level validation. Record the refresh time and applied filters.

For the Executive Summary page, also run
`sql/validation/powerbi_executive_summary_validation.sql`. Confirm the four KPI
rows match the cards, including null values and availability statuses. Confirm
trend totals equal the source transaction totals before applying slicers, then
spot-check at least one month and payer combination.

The tracked PBIX must be saved only after both pages refresh successfully and
totals reconcile. Screenshots must be captured only after that validation; an
empty or disconnected report is not a deliverable.
