select
    concat('code_exception:', validation_id) as exception_id,
    validation_id,
    record_type,
    record_id,
    claim_id,
    patient_id,
    code_type,
    code_position,
    source_code,
    normalized_code,
    service_at,
    code_system_known,
    reference_code_matched,
    reference_version,
    reference_effective_start,
    reference_effective_end,
    validation_status,
    validation_reason,
    is_invalid_reference_code,
    case
        when validation_status = 'incomplete_required_code' then 'incomplete_record'
        when validation_status = 'reference_version_unavailable'
            then 'reference_version_unavailable'
        when validation_status = 'reference_date_unavailable'
            then 'reference_date_unavailable'
        when validation_status = 'unknown_code_system' then 'code_system_unknown'
        else 'code_reference_review'
    end as exception_type
from {{ ref('int_claim_code_validation') }}
where is_exception
