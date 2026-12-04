with incomplete_encounters as (
    select
        concat(
            'incomplete:encounter:',
            coalesce(encounter_id, concat(load_id, ':', source_row_number)),
            ':', missing.reason_code
        ) as exception_id,
        'encounter' as entity_type,
        encounter_id as primary_identifier,
        patient_id as related_identifier,
        missing.reason_code,
        source_filename,
        source_row_number,
        load_id,
        loaded_at_utc
    from {{ ref('stg_encounters') }}
    cross join lateral (
        values
            ('missing_encounter_id', encounter_id is null),
            ('missing_patient_id', patient_id is null),
            ('missing_encounter_start_at', encounter_start_at is null)
    ) as missing(reason_code, is_missing)
    where missing.is_missing
),

incomplete_claims as (
    select
        concat(
            'incomplete:claim:',
            coalesce(claim_id, concat(load_id, ':', source_row_number)),
            ':', missing.reason_code
        ) as exception_id,
        'claim' as entity_type,
        claim_id as primary_identifier,
        patient_id as related_identifier,
        missing.reason_code,
        source_filename,
        source_row_number,
        load_id,
        loaded_at_utc
    from {{ ref('stg_claims') }}
    cross join lateral (
        values
            ('missing_claim_id', claim_id is null),
            ('missing_patient_id', patient_id is null),
            ('missing_service_at', service_at is null)
    ) as missing(reason_code, is_missing)
    where missing.is_missing
),

incomplete_transactions as (
    select
        concat(
            'incomplete:claim_transaction:',
            coalesce(transaction_id, concat(load_id, ':', source_row_number)),
            ':', missing.reason_code
        ) as exception_id,
        'claim_transaction' as entity_type,
        transaction_id as primary_identifier,
        claim_id as related_identifier,
        missing.reason_code,
        source_filename,
        source_row_number,
        load_id,
        loaded_at_utc
    from {{ ref('stg_claims_transactions') }}
    cross join lateral (
        values
            ('missing_transaction_id', transaction_id is null),
            ('missing_claim_id', claim_id is null),
            ('missing_patient_id', patient_id is null),
            ('missing_transaction_type', transaction_type is null)
    ) as missing(reason_code, is_missing)
    where missing.is_missing
),

incomplete_procedures as (
    select
        concat(
            'incomplete:procedure:', load_id, ':', source_row_number,
            ':', missing.reason_code
        ) as exception_id,
        'procedure' as entity_type,
        procedure_code as primary_identifier,
        encounter_id as related_identifier,
        missing.reason_code,
        source_filename,
        source_row_number,
        load_id,
        loaded_at_utc
    from {{ ref('stg_procedures') }}
    cross join lateral (
        values
            ('missing_procedure_code', procedure_code is null),
            ('missing_encounter_id', encounter_id is null),
            ('missing_patient_id', patient_id is null),
            ('missing_procedure_start_at', procedure_start_at is null)
    ) as missing(reason_code, is_missing)
    where missing.is_missing
)

select * from incomplete_encounters
union all
select * from incomplete_claims
union all
select * from incomplete_transactions
union all
select * from incomplete_procedures
