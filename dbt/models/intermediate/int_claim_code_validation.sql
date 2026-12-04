{{ config(materialized='view') }}

with icd_reference as (
    select
        upper(replace(btrim(code), '.', '')) as normalized_code,
        min(_effective_start) as effective_start,
        max(_effective_end) as effective_end,
        min(_dataset_id) as reference_version
    from {{ source('raw_cms', 'cms_icd10cm_fy2027') }}
    where nullif(btrim(code), '') is not null
    group by upper(replace(btrim(code), '.', ''))
),

procedure_reference_union as (
    select
        upper(btrim(hcpcs_code)) as normalized_code,
        _effective_start as effective_start,
        _effective_end as effective_end,
        _dataset_id as reference_version
    from {{ source('raw_cms', 'cms_hcpcs_2026_q4') }}
    where nullif(btrim(hcpcs_code), '') is not null

    union all

    select
        upper(btrim(hcpcs_code)) as normalized_code,
        _effective_start as effective_start,
        _effective_end as effective_end,
        _dataset_id as reference_version
    from {{ source('raw_cms', 'cms_mpfs_rvu26d') }}
    where nullif(btrim(hcpcs_code), '') is not null
),

procedure_reference as (
    select
        normalized_code,
        min(effective_start) as effective_start,
        max(effective_end) as effective_end,
        string_agg(distinct reference_version, ',' order by reference_version)
            as reference_version
    from procedure_reference_union
    group by normalized_code
),

diagnosis_occurrences as (
    select
        concat('claim:', claim.claim_id, ':diagnosis:', diagnosis.position)
            as validation_id,
        'claim' as record_type,
        claim.claim_id as record_id,
        claim.claim_id,
        claim.patient_id,
        'diagnosis' as code_type,
        diagnosis.position as code_position,
        diagnosis.source_code,
        upper(replace(btrim(diagnosis.source_code), '.', '')) as normalized_code,
        claim.service_at as service_at,
        diagnosis.position = 1 as is_required_code,
        false as code_system_known
    from {{ ref('fct_claims') }} as claim
    cross join lateral (
        values
            (1, claim.diagnosis_1_code),
            (2, claim.diagnosis_2_code),
            (3, claim.diagnosis_3_code),
            (4, claim.diagnosis_4_code),
            (5, claim.diagnosis_5_code),
            (6, claim.diagnosis_6_code),
            (7, claim.diagnosis_7_code),
            (8, claim.diagnosis_8_code)
    ) as diagnosis(position, source_code)
),

diagnosis_validation as (
    select
        diagnosis_occurrences.*,
        icd_reference.reference_version,
        icd_reference.effective_start as reference_effective_start,
        icd_reference.effective_end as reference_effective_end,
        icd_reference.normalized_code is not null as reference_code_matched,
        case
            when diagnosis_occurrences.normalized_code is null
             and diagnosis_occurrences.is_required_code then 'incomplete_required_code'
            when diagnosis_occurrences.normalized_code is null then 'blank_optional'
            when icd_reference.normalized_code is null then 'unknown_code_system'
            when diagnosis_occurrences.service_at is null then 'reference_date_unavailable'
            when diagnosis_occurrences.service_at::date
                not between icd_reference.effective_start and icd_reference.effective_end
                then 'reference_version_unavailable'
            else 'reference_match_unconfirmed_system'
        end as validation_status
    from diagnosis_occurrences
    left join icd_reference
        on diagnosis_occurrences.normalized_code = icd_reference.normalized_code
),

procedure_occurrences as (
    select
        concat('transaction:', transaction_id, ':procedure') as validation_id,
        'claim_transaction' as record_type,
        transaction_id as record_id,
        claim_id,
        patient_id,
        'procedure' as code_type,
        1 as code_position,
        procedure_code as source_code,
        upper(btrim(procedure_code)) as normalized_code,
        from_at as service_at,
        transaction_type = 'CHARGE' as is_required_code,
        false as code_system_known
    from {{ ref('fct_claims_transactions') }}
),

procedure_validation as (
    select
        procedure_occurrences.*,
        procedure_reference.reference_version,
        procedure_reference.effective_start as reference_effective_start,
        procedure_reference.effective_end as reference_effective_end,
        procedure_reference.normalized_code is not null as reference_code_matched,
        case
            when procedure_occurrences.normalized_code is null
             and procedure_occurrences.is_required_code then 'incomplete_required_code'
            when procedure_occurrences.normalized_code is null then 'blank_optional'
            when procedure_reference.normalized_code is null then 'unknown_code_system'
            when procedure_occurrences.service_at is null then 'reference_date_unavailable'
            when procedure_occurrences.service_at::date
                not between procedure_reference.effective_start
                    and procedure_reference.effective_end
                then 'reference_version_unavailable'
            else 'reference_match_unconfirmed_system'
        end as validation_status
    from procedure_occurrences
    left join procedure_reference
        on procedure_occurrences.normalized_code = procedure_reference.normalized_code
)

select
    *,
    case
        when validation_status = 'incomplete_required_code'
            then 'required code is blank'
        when validation_status = 'unknown_code_system'
            then 'source code system is not declared and no selected reference code matched'
        when validation_status = 'reference_date_unavailable'
            then 'service date is unavailable for reference-version validation'
        when validation_status = 'reference_version_unavailable'
            then 'code matched a selected reference but service date is outside its effective period'
        when validation_status = 'reference_match_unconfirmed_system'
            then 'code matched the selected reference but the source code system is not declared'
        else null
    end as validation_reason,
    validation_status not in ('blank_optional', 'reference_match_unconfirmed_system')
        as is_exception,
    false as is_invalid_reference_code
from diagnosis_validation

union all

select
    *,
    case
        when validation_status = 'incomplete_required_code'
            then 'required code is blank'
        when validation_status = 'unknown_code_system'
            then 'source code system is not declared and no selected reference code matched'
        when validation_status = 'reference_date_unavailable'
            then 'service date is unavailable for reference-version validation'
        when validation_status = 'reference_version_unavailable'
            then 'code matched a selected reference but service date is outside its effective period'
        when validation_status = 'reference_match_unconfirmed_system'
            then 'code matched the selected reference but the source code system is not declared'
        else null
    end as validation_reason,
    validation_status not in ('blank_optional', 'reference_match_unconfirmed_system')
        as is_exception,
    false as is_invalid_reference_code
from procedure_validation
