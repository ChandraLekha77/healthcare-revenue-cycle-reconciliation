# Core Analytical Data Model

## Purpose and data boundary

The core layer provides stable dimensions and facts over the typed Synthea
staging models. Every patient, encounter, claim, transaction, payer, amount, and
financial attribute remains synthetic. The models do not represent real patient
care, actual hospital revenue, payer contracts, or real financial performance.

## Model relationships

```mermaid
flowchart LR
    DP[dim_patients] --> FE[fct_encounters]
    DY[dim_payers] --> FE
    DP --> FC[fct_claims]
    DP --> FT[fct_claims_transactions]
    FC --> FT
    DPR[dim_procedures]
```

`dim_procedures` is intentionally not connected to the transaction fact. The
current claims-transactions source contains 240 distinct procedure values not
present in the procedures source, and the source does not establish that both
fields use the same code system.

## Model grains and identifiers

| Model | Grain | Primary identifier | Supported relationships |
| --- | --- | --- | --- |
| `dim_patients` | One synthetic patient | `patient_id` | Referenced by encounters, claims, and transactions |
| `dim_payers` | One synthetic payer | `payer_id` | Referenced by encounters when payer ID is present |
| `dim_procedures` | One observed procedure code | `procedure_code` | No fact relationship asserted in Day 10 |
| `fct_encounters` | One synthetic encounter | `encounter_id` | Patient and nullable payer |
| `fct_claims` | One synthetic claim header | `claim_id` | Patient; no authoritative encounter relationship |
| `fct_claims_transactions` | One synthetic transaction | `transaction_id` | Claim and patient |

The current validated source snapshot contains 1,163 patients, 10 payers, 170
distinct procedure codes, 61,459 encounters, 117,889 claims, and 711,238 claim
transactions. These are source-profile counts, not database build results.

Source profiling found zero orphan patient relationships in encounters, claims,
transactions, and procedures; zero orphan payer relationships in encounters;
zero orphan encounter relationships in procedures; and zero orphan claim
relationships in transactions. The dbt relationship tests enforce only the
relationships represented in the six Day 10 core models.

## Procedure description rule

Six observed procedure codes have more than one source description, with up to
four variants for a code. `dim_procedures.procedure_description` is populated
only when exactly one distinct description exists. Conflicting descriptions
produce `NULL`, while `description_variant_count` exposes the conflict. No
description is selected arbitrarily and no CMS code system is inferred.

## Test policy

- Primary identifiers receive `not_null` and `unique` tests.
- Required foreign keys receive `not_null` and `relationships` tests.
- Nullable encounter payer IDs receive a relationship test; dbt ignores nulls.
- `gender` accepts `F` and `M`, the values present in the pinned patient source.
- Transaction type accepts `CHARGE`, `PAYMENT`, `TRANSFERIN`, and `TRANSFEROUT`,
  the categories present in the pinned claims-transactions source.
- No accepted-values tests are applied to claim statuses, encounter classes,
  diagnosis codes, procedure codes, or financial fields because a complete,
  authoritative value domain is not documented for those fields.

## Explicit exclusions

- Claims are not joined to encounters by amount, date, patient, or provider.
- Insurance/member identifiers are not assumed to equal payer identifiers.
- Procedure codes are not assumed to be CPT, HCPCS, SNOMED CT, or another code
  system without explicit source evidence.
- MPFS values are not payer-specific contractual allowed amounts.
- Core models do not classify denials, underpayments, revenue leakage, or A/R.
