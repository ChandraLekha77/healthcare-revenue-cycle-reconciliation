# Data Dictionary

## Staging-layer conventions

The staging layer contains typed, consistently named views over the preserved
Synthea raw tables. These records and every financial value in them are
synthetic. They do not represent real patients, actual hospital revenue, payer
contracts, or real financial performance.

### Null and parse handling

- Leading and trailing whitespace is removed from normalized text.
- Empty or whitespace-only strings become SQL `NULL`; missing values are never
  replaced with zero, an empty identifier, or a fabricated date.
- Dates, timestamps, integers, and numerics are cast only when PostgreSQL can
  accept the source value. An invalid value becomes typed `NULL`.
- Every transformed date, code, or amount that can affect analysis retains a
  corresponding `_raw` field. All rows retain `source_filename`,
  `source_row_number`, `load_id`, and `loaded_at_utc`.
- Code formatting is limited to trimming and uppercase normalization. Staging
  does not infer a code system, insert ICD decimal points, or treat a Synthea
  code as CPT, HCPCS, or ICD without evidence.

### Duplicate handling

- `patients`, `encounters`, `claims`, `claims_transactions`, and `payers` use
  their documented identifier as the staging grain. If an identifier repeats,
  the row from the newest load is retained; source row number breaks a remaining
  tie deterministically.
- `procedures`, `medications`, and `conditions` have no selected source record
  identifier. Only records identical across every published source field are
  collapsed. Equal amounts, dates, or codes alone never establish a duplicate.
- `source_duplicate_count` records the raw group size and `duplicate_rank = 1`
  identifies the retained row. Excluded copies remain available in `raw`.
- Required-key nulls are not silently discarded. dbt `not_null` tests surface
  them as data-quality failures.

## Staging models

| Model | Grain | Current source rows | Primary typed fields |
| --- | --- | ---: | --- |
| `stg_patients` | One row per `patient_id` | 1,163 | Dates, coordinates, synthetic cumulative amounts |
| `stg_encounters` | One row per `encounter_id` | 61,459 | UTC-aware timestamps, codes, synthetic amounts |
| `stg_procedures` | One source procedure event | 83,823 | Timestamps, procedure/reason codes, synthetic base cost |
| `stg_medications` | One source medication event | 56,430 | Timestamps, codes, dispenses, synthetic amounts |
| `stg_conditions` | One source condition event | 38,094 | Timestamps and condition code |
| `stg_claims` | One row per `claim_id` | 117,889 | Claim timestamps, diagnosis fields, outstanding amounts |
| `stg_claims_transactions` | One row per `transaction_id` | 711,238 | Transaction timestamps, codes, units, signed amounts |
| `stg_payers` | One row per `payer_id` | 10 | Synthetic aggregate counts and amounts |

The row counts above describe the validated November 2021 source snapshot. They
are not a claim that the staging views were executed when PostgreSQL is
unavailable. A successful staging run must compare actual raw and staging counts
and explain any reduction using `source_duplicate_count`.
