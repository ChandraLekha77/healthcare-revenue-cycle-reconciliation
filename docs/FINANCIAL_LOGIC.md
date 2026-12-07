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
