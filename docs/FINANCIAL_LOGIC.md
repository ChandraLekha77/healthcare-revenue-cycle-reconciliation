# Financial Transaction and Claim Balance Logic

## 1. Data boundary

All financial fields are synthetic Synthea values. The models do not represent
actual provider revenue, contractual reimbursement, cash deposits, or a general
ledger. CMS MPFS values are not used as contractual allowed amounts.

## 2. Observed transaction fields and types

The pinned source contains 711,238 transaction rows for 117,889 claims. The
observed `TYPE` values are `CHARGE`, `PAYMENT`, `TRANSFERIN`, and `TRANSFEROUT`.
No separate adjustment transaction type is present. The `ADJUSTMENTS` component
is blank throughout the profiled snapshot, and no adjustment reason or write-off
indicator is available.

The models therefore do not infer contractual adjustments, other adjustments,
or write-offs. `contractual_adjustment_amount` and `write_off_amount` remain
null. Any future nonzero adjustment component is retained as
`unclassified_adjustment_amount` and forces review until its semantics are
approved.

## 3. Sign convention

Source values remain unchanged in dedicated source columns. The calculated
financial effect uses this claim-balance convention:

| Category | Source value | Calculated effect |
| --- | --- | --- |
| Charge | `AMOUNT` on `CHARGE` | Positive |
| Payment | `PAYMENTS` on `PAYMENT` | Negative |
| Transfer in | `TRANSFERS` on `TRANSFERIN` | Positive |
| Transfer out | `TRANSFERS` on `TRANSFEROUT` | Negative |
| Unclassified type | Preserved source fields | Zero pending review |
| Unclassified adjustment | `ADJUSTMENTS` | Excluded pending approved semantics |

Transfers are not revenue or payment. They move responsibility and should net
to zero at claim grain when paired. They remain separate so unpaired activity
is visible.

## 4. Claim balance calculation

`fct_accounts_receivable` has one row per claim and calculates:

```text
calculated outstanding balance =
    gross charges
  - payments
  + transfer-in amounts
  - transfer-out amounts
```

The model compares the result with the sum of the three source claim outstanding
components. A fixed `0.01` tolerance is disclosed in every row. Negative
calculated balances are review exceptions, not automatically refunds,
overpayments, or data errors.

## 5. Reconciliation statuses

- `reconciled_within_tolerance`: calculated and source balances differ by no
  more than 0.01.
- `balance_mismatch_review`: supported inputs exist but balances differ.
- `negative_calculated_balance_review`: calculation is below -0.01.
- `source_balance_unavailable`: all source claim outstanding components are null.
- `unsupported_adjustment_activity_review`: a nonzero adjustment component is
  present without supported classification semantics.
- `unclassified_transaction_type_review`: a future transaction type is not in
  the documented mapping.

The pinned file profile produced 104,611 claims at zero calculated balance and
13,278 negative calculated balances, while source claim outstanding components
sum to zero. These are file-profile results; PostgreSQL/dbt execution must
independently confirm them.

## 6. Financial KPI model contract

`mart_financial_kpis` stores one row per KPI with `metric_value`, explicit
`numerator` and `denominator`, `metric_unit`, `availability_status`, the
data-driven reporting as-of date, and a concise formula description. An
unsupported KPI remains present with a null value and an explanatory status;
missing prerequisites are never defaulted to zero.

### 6.1 Gross charges

```text
gross charges = sum(CHARGE transaction AMOUNT)
```

The calculation includes transactions classified `CHARGE` and excludes payment,
transfer, and unclassified transaction types. It preserves the synthetic source
amount and does not convert charges to expected reimbursement or revenue.

### 6.2 Observed net collections

```text
observed net collections = sum(PAYMENT transaction PAYMENTS component)
```

The selected snapshot has no supported refund, recoupment, reversal, deposit,
or cash-posting classification. Consequently, this measure represents observed
synthetic payment components only. A future unclassified transaction type makes
the availability status partial until reviewed.

### 6.3 Collection rates

The source supports this noncontractual comparison:

```text
gross collection rate = observed net collections / gross charges
```

The numerator is observed payment components and the denominator is source
charges. A zero denominator produces null, not zero. This comparison is not the
standard net collection rate.

The standard requested metric is defined as:

```text
net collection rate =
    observed net collections
    / (gross charges - contractual adjustments)
```

Its numerator is available, but the denominator is not: the extract contains no
supported contractual-adjustment classification. `net_collection_rate` is
therefore null with status `unavailable_missing_contractual_adjustments`.
Neither the unclassified adjustment component nor CMS MPFS values substitute
for contractual adjustments.

## 7. Days in accounts receivable

The model uses a positive-balance-weighted age methodology rather than an
annualized revenue proxy:

```text
claim age = reporting as-of date - claim service date

days in A/R =
    sum(positive calculated balance * claim age)
    / sum(positive calculated balance with a usable service date)
```

The reporting as-of date is the maximum supported date across claim service and
last transaction dates in the analytical dataset. This avoids aging a pinned
historical snapshot to the current wall-clock date. Only calculated balances
greater than `0.01` are open A/R. Zero and negative balances remain in
`fct_ar_aging` as `not_open_ar`; missing service dates are `unknown_age` and are
excluded from both numerator and denominator. If no positive dated A/R exists,
the KPI is null with status `unavailable_no_positive_aged_ar`.

Claim service date is the aging anchor because it is consistently available at
claim grain in the implemented analytical model. The extract does not provide a
single approved statement date, first-bill date, or adjudication date that can
be applied consistently across payer responsibility. Last transaction date is
used only to establish the dataset as-of boundary, not to reset claim age.

Eligible dated positive balances use these mutually exclusive buckets:

| Bucket | Rule |
| --- | --- |
| `0_30` | 0 through 30 days, inclusive |
| `31_60` | 31 through 60 days, inclusive |
| `61_90` | 61 through 90 days, inclusive |
| `90_plus` | More than 90 days |

Future-dated service records would produce a negative age and require review;
they are not expected in the pinned snapshot. Claim-level rows remain in
`fct_ar_aging` even when excluded from the eligible population:

- balances of `0.01` or less, including zero and negative balances, are
  `not_open_ar` and contribute zero eligible outstanding balance;
- positive balances with missing service dates are `unknown_age` and are not
  assigned to a numeric bucket; and
- balances greater than `0.01` with a service date contribute their full
  calculated claim balance to exactly one aging bucket.

`mart_ar_aging_by_payer` aggregates eligible balances by claim primary-insurance
identifier and aging bucket. Payer attribution follows the same limitation as
the payer-mix model: unmatched values, including source identifier `0`, remain
`UNMAPPED_PRIMARY_INSURANCE_ID` and are not reclassified as self-pay.

The `ar_aging_reconciliation` test independently compares aggregate bucket claim
counts and balances with the eligible claim-level population. It also prevents
duplicate payer/bucket groups. A zero eligible population must reconcile to zero;
it is not evidence that the source is a complete accounting A/R subledger.

This is a portfolio weighted average age, not the alternative finance formula
of ending A/R divided by average daily net patient-service revenue. Net revenue
is unavailable because contractual adjustments are unsupported.

## 8. Denial and write-off rates

No source-supported denial indicator, denial reason, denied amount, or final
adjudication population is present. No write-off transaction type, reason, or
approved write-off amount is present. Accordingly:

```text
denial rate = unavailable
write-off rate = unavailable
```

Both KPI rows have null numerators, denominators, and values with explicit
availability statuses. Claim status strings, zero balances, negative calculated
balances, and unclassified adjustments are not treated as denials or write-offs.

## 9. Payer mix

`mart_payer_mix` uses a payment basis:

```text
payer payment amount =
    sum(claim payment amount grouped by claim primary insurance identifier)

payer mix rate = payer payment amount / total payment amount
```

Payment transaction `PATIENTINSURANCEID` values do not map to the payer reference
in the pinned snapshot, so they are not used as payer keys. Claim primary
insurance identifiers are used instead and joined to `dim_payers`. The literal
source identifier `0` and any future unmatched identifier remain
`UNMAPPED_PRIMARY_INSURANCE_ID`; they are not silently interpreted as self-pay.

This basis attributes all claim payments to the claim's primary insurance
identifier. It cannot separate patient, primary, and secondary portions, and it
does not prove which entity remitted a payment. Claims with zero payments remain
in claim counts but contribute zero to payment mix. A zero total-payment
denominator produces null payer-mix rates.

## 10. KPI validation

`financial_kpi_consistency` independently recalculates gross charges, observed
net collections, and gross collection rate from claim balances; asserts that
unsupported net collection, denial, and write-off values remain null; and checks
that payer-mix rates sum to one when a nonzero denominator exists. Database
execution remains required before publishing KPI results.
