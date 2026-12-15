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
- `mart_payer_performance`
- `mart_ar_aging_detail`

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

## Payer Performance page

Create a page named `Payer Performance` using only
`mart_payer_performance` for its payer-level visuals. Add a single-select or
multi-select slicer for `payer_name`; retain `payer_basis_id` in detail tables so
identically named or unmapped payer values remain distinguishable.

Use these visuals:

| Visual | Field or measure | Display rule |
| --- | --- | --- |
| Payments card | `Payer Payments` | Currency; observed synthetic payment components |
| Outstanding balance card | `Payer Outstanding Balance` | Currency; eligible positive calculated A/R only |
| Payment speed card | `Payer Average Payment Days` | Days; blank when no supported interval exists |
| Payer mix card | `Payer Mix Rate` | Percentage of portfolio payments |
| Payment comparison | `payer_name`, `Payer Payments` | Sorted descending bar chart |
| Outstanding comparison | `payer_name`, `Payer Outstanding Balance` | Sorted descending bar chart |
| Payment-speed comparison | `payer_name`, `Payer Average Payment Days` | Exclude blank measures; show status in tooltip |
| Payer mix | `payer_name`, `Payer Mix Rate` | Bar chart; payment basis stated in subtitle |

Add a detail matrix containing payer name, payer ID, payments, payer mix,
outstanding balance, open A/R claims, average payment days, payment-speed status,
potential variance amount/status, denied amount/status, and data-as-of date.
Unavailable fee-schedule variance and denial values must remain blank. Show their
status text in the matrix or adjacent status cards; never replace missing source
support with zero. A future fee-schedule variance is a review indicator and must
not be labelled a contractual underpayment.

Payment speed is the unweighted mean calendar days from claim service date to
the first positive observed payment transaction. Claims with missing dates or a
payment before service are excluded, and the status discloses partial coverage.
The payer filter must affect every visual on this page. `Payer Mix Rate` removes
only payer filters from its denominator so the selected payer remains comparable
with the complete portfolio payment total.

Recommended layout:

```text
Payer Performance                                      [Payer slicer]
[Payments] [Outstanding A/R] [Avg Payment Days] [Payer Mix]
[Payments by payer                  ] [Outstanding A/R by payer]
[Payment speed by payer             ] [Payment-basis payer mix ]
[Payer detail and availability-status matrix                      ]
```

Keep a visible statement that all financial values are synthetic and payer
attribution uses the claim primary-insurance identifier rather than proof of the
actual remitting entity.

## A/R Aging page

Create a page named `A/R Aging` from `mart_ar_aging_detail`. Apply page filters
`is_open_ar = TRUE` and `days_in_ar is not blank` so the four approved buckets
represent only dated positive calculated balances. Sort `ar_aging_bucket` by
`aging_bucket_sort_order` and display the labels as `0–30`, `31–60`, `61–90`,
and `90+`; do not change the stored model values.

Use these visuals:

| Visual | Fields or measure | Display rule |
| --- | --- | --- |
| Outstanding A/R card | `AR Aging Outstanding Balance` | Currency |
| Open claims card | `AR Aging Open Claim Count` | Whole number |
| Data-as-of card | `AR Aging Data As Of` | Date |
| Aging distribution | `ar_aging_bucket`, `AR Aging Outstanding Balance` | Column chart sorted 1–4 |
| Payer aging matrix | `payer_name`, `ar_aging_bucket`, `AR Aging Outstanding Balance` | Show payer ID in tooltip/detail |
| Department revenue | `department_id`, `AR Aging Gross Charges`, `AR Aging Payments` | Identifier-level analysis only |
| Provider revenue | `provider_id`, `AR Aging Gross Charges`, `AR Aging Payments` | Top-N bar chart plus complete detail table |

Add slicers for payer, aging bucket, department ID, provider ID, and service date.
Every slicer must affect all page visuals unless a visible annotation states an
exception. Department and provider fields are included because the pinned claims
file has 117,889 of 117,889 rows populated for each. The source contains 7
department IDs and 1,123 provider IDs, but supplies no dimension names or
organizational hierarchy. Do not infer names, specialties, facilities, or owners.

Revenue visuals use synthetic source charges and observed payment components;
they are not net revenue or contractual reimbursement. A/R values use only the
documented positive calculated-balance population.

Recommended layout:

```text
A/R Aging                       [Payer] [Bucket] [Department] [Provider]
[Outstanding A/R] [Open Claims] [Data As Of]
[Outstanding balance by aging bucket                           ]
[Payer x aging matrix                    ] [Department revenue ]
[Provider revenue analysis                                     ]
```

## Integrated report navigation

The report must contain exactly these five visible analytical pages in order:

1. `Executive Summary`
2. `Claims Reconciliation`
3. `Payer Performance`
4. `A/R Aging`
5. `Data Quality`

Add the same page navigator to each page, keep page names and measure formatting
consistent, and retain the synthetic-data disclaimer on every page. Sync payer
slicers only between pages whose models use the documented claim-primary-
insurance attribution. Do not sync transaction-month and claim-service-date
slicers because they represent different date grains. Keep unavailable-value
statuses visible and do not convert null financial measures to zero.

Before saving, refresh every imported table, verify that no visual has a query or
relationship error, test the page navigator, clear all filters, and execute each
page's validation SQL. Then test at least one payer filter and one A/R bucket
filter against equivalent SQL predicates. Save the validated report as
`powerbi/dashboards/healthcare_revenue_cycle.pbix`.

## Validation

Run `sql/validation/powerbi_phase1_validation.sql` against PostgreSQL and compare
each card with the corresponding SQL result. The Power BI filter context must be
cleared for total-level validation. Record the refresh time and applied filters.

For the Executive Summary page, also run
`sql/validation/powerbi_executive_summary_validation.sql`. Confirm the four KPI
rows match the cards, including null values and availability statuses. Confirm
trend totals equal the source transaction totals before applying slicers, then
spot-check at least one month and payer combination.

For the Payer Performance page, run
`sql/validation/powerbi_payer_performance_validation.sql`. With all Power BI
filters cleared, reconcile portfolio payments and eligible positive A/R to the
first two SQL result sets. Then compare every payer row with the third result set
and repeat for at least one payer selection. The fourth query must return zero
rows; any returned row means an unsupported value was displayed as available.

For the A/R Aging page, run
`sql/validation/powerbi_ar_aging_validation.sql`. Reconcile the unfiltered card
to the first two results, the four chart buckets to the third result, and the
payer matrix to the fourth result. The department and provider visuals must
match the fifth and sixth results. Repeat at least one payer-and-bucket selection
using equivalent `WHERE` predicates.

The tracked PBIX must be saved only after all five pages refresh successfully and
totals reconcile. Screenshots must be captured only after that validation; an
empty or disconnected report is not a deliverable.
