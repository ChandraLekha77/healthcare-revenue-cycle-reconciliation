# Reconciliation Rules

## 1. Data boundary

All records and financial values used by these rules are synthetic Synthea data.
The results do not represent actual patients, hospital billing, payer contracts,
or real financial performance. Matching identifies supported source relationships;
it does not prove clinical, billing, contractual, or accounting correctness.

## 2. Encounter-to-claim matching

### 2.1 Identifier inspection

The pinned source snapshot contains:

- 61,459 distinct encounter `Id` values;
- 117,889 distinct claim `Id` values, with no overlap with encounter IDs;
- 61,459 distinct claim `APPOINTMENTID` values;
- complete overlap between claim `APPOINTMENTID` and encounter `Id`;
- no blank claim appointment IDs; and
- zero patient, provider, or service-timestamp disagreements after the direct
  appointment-to-encounter link is applied.

Patient/provider/date composites are not used as matching keys. They are not
unique enough to establish a defensible relationship and produced duplicated
candidate rows during profiling.

### 2.2 Approved rule

A claim matches an encounter only when:

```text
claim.appointment_id = encounter.encounter_id
AND claim.patient_id = encounter.patient_id
```

Patient equality is a required guard. Provider ID and exact service timestamp
are reported as validation mismatch counts but do not independently create a
match. Amount equality is never used.

### 2.3 Encounter classifications

| Status | Rule | Interpretation |
| --- | --- | --- |
| `unmatched` | Matched claim count = 0 | Potentially unbilled review candidate; not proof billing was required |
| `matched_single_claim` | Matched claim count = 1 | One supported claim relationship |
| `matched_multiple_claims_review` | Matched claim count > 1 | Multiple linked claims requiring review; not automatically duplicates |

The eligible denominator is every distinct encounter in `fct_encounters`.
There is no source field supporting exclusion of nonbillable encounters.

```text
encounter-to-claim match rate =
distinct encounters with at least one matched claim
/ all distinct encounters
```

Source profiling produced 61,459 matched encounters, zero unmatched encounters,
and 26,871 encounters linked to multiple claims, for a 100% profiled match rate.
These are file-profile results; database model execution must independently
confirm them.

### 2.4 Limitations

- `APPOINTMENTID` is not named `ENCOUNTERID`; the relationship is supported by
  complete identifier overlap and validation in this pinned dataset.
- A future source version must be reprofiled before assuming the rule remains valid.
- Multiple claims can represent supported billing behavior; they are review
  candidates, not duplicate claims without an approved duplicate rule.
- Unmatched encounters are labelled potentially unbilled only.

## 3. Claim-to-transaction and payment matching

### 3.1 Identifier and transaction inspection

`claims_transactions.CLAIMID` directly references `claims.Id`. The current
snapshot has 117,889 claims, all with at least one linked transaction and no
orphan transaction claim IDs. Of these, 114,507 claims have multiple transaction
rows, 114,479 have payment activity, and 3,410 have transactions but no payment
transaction.

Observed transaction types and their supported classification are:

| Source `TYPE` | Classification |
| --- | --- |
| `CHARGE` | Charge activity |
| `PAYMENT` | Payment activity |
| `TRANSFERIN` | Transfer-in activity |
| `TRANSFEROUT` | Transfer-out activity |
| Any future or null value | Other/unclassified activity |

No `ADJUSTMENT` transaction type appears in the pinned source. Adjustment
activity is therefore reported only from the separate `ADJUSTMENTS` component;
it is not invented from another transaction type. The current component is empty.

### 3.2 Approved rule

A transaction matches a claim only when:

```text
transaction.claim_id = claim.claim_id
```

Patient, amount, date, appointment, and charge identifiers are validation or
lineage attributes, not alternative claim-matching keys.

### 3.3 Claim classifications

| Status | Rule |
| --- | --- |
| `no_transactions` | No linked transaction rows |
| `transactions_no_payment` | Transactions exist but no `PAYMENT` row exists |
| `payment_activity_outstanding_unknown` | Payment exists and claim outstanding components are all null |
| `payment_activity_with_reported_outstanding` | Payment exists and summed claim outstanding components are greater than zero |
| `payment_activity_no_reported_outstanding` | Payment exists and summed claim outstanding components equal zero |

`payment_activity_no_reported_outstanding` is deliberately not called fully
paid. The project has no contractual allowed amount, remittance adjudication,
deposit reconciliation, or approved transfer-netting logic. A payment amount
less than charges is not automatically an underpayment or partial payment.

The claim-to-transaction match-rate denominator is every distinct claim in
`fct_claims`:

```text
claim-to-transaction match rate =
distinct claims with at least one linked transaction
/ all distinct claims
```

Source profiling produced a 100% claim-to-transaction match rate. It also
classified 114,479 claims as payment activity with no reported outstanding
balance and 3,410 as transactions with no payment. These are file-profile
results, not a substitute for a successful dbt build.

### 3.4 Amount handling and limitations

- Source signs are preserved; no sign normalization is introduced here.
- `AMOUNT` supplies charge values for observed `CHARGE` rows.
- `PAYMENTS`, `ADJUSTMENTS`, and `TRANSFERS` remain separate source components.
- Multiple transactions are reported, not collapsed into a single payment.
- No claim is classified as fully paid, denied, underpaid, or financially
  reconciled by these matching models.

## 4. Reconciliation exception rules

### 4.1 Potentially unbilled care

`fct_unbilled_encounters` contains encounters classified `unmatched` by the
approved encounter-to-claim rule in section 2. Each row is a review candidate,
not proof that the encounter should have generated a bill.

### 4.2 Duplicate claims

The only approved deterministic duplicate rule is a repeated source claim
identifier. `fct_duplicate_claims` reports the retained staged claim and its
source occurrence count when `claim_id` appears more than once. Claims linked
to the same encounter, patient, date, provider, or amount are not automatically
duplicates. The current source profile found no repeated claim identifiers;
database execution must confirm that result.

### 4.3 Diagnosis and procedure code validation

Claim diagnosis positions are compared with the selected CMS ICD-10-CM
reference. Claim-transaction procedure codes are compared with the union of
selected CMS HCPCS and MPFS procedure identifiers. Codes are normalized only
for comparison by trimming, uppercasing, and removing ICD punctuation; source
values remain available.

The Synthea extracts do not declare the code system for these fields, and the
selected CMS references are 2026/2027 releases while source service dates are
historical. Consequently, a populated code that does not match a selected
reference is `unknown_code_system`, not `invalid`. A code is invalid only when
its system and an applicable effective reference version are known and it still
does not match. No such supported invalid classification is available from the
current extracts.

Blank optional diagnosis positions are not exceptions. A blank procedure code
on a transaction is `incomplete_required_code`. Missing reference dates or
versions are reported separately and never silently converted to invalid.

### 4.4 Incomplete records

`fct_incomplete_records` flags only fields required by implemented identifiers,
relationships, or service dating: entity and patient identifiers, encounter or
claim links, transaction type, procedure code, and applicable service dates.
Fields absent from the selected extract are not treated as errors merely because
another source version might contain them.

`fct_reconciliation_exceptions` unions these categories into one review queue
with exception type, entity, primary and related identifiers, source code where
applicable, reason code, and reason detail.

## 5. Reconciliation summary and data quality metrics

`reconciliation_summary` contains the two matching rates defined in sections 2
and 3, the total unified exception count, and counts by exception type. Rate
rows retain numerator and denominator; zero denominators produce a null rate.

`data_quality_summary` reports:

- missing documented required-field exceptions;
- repeated claim identifier groups and participating source rows;
- proven invalid reference-code occurrences;
- occurrences whose code system is unknown; and
- occurrences lacking an applicable reference version or usable service date.

Singular dbt tests recalculate every summary metric from the detail models. A
test returns rows when a summary value is missing, unexpected, or different
from its underlying detail count. Metrics describe synthetic source quality and
reconciliation coverage; they are not measures of real clinical or financial
performance.
