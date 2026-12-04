select
    concat('unbilled:', encounter_id) as exception_id,
    'potential_unbilled_care' as exception_type,
    'encounter' as entity_type,
    encounter_id as primary_identifier,
    patient_id as related_identifier,
    null::text as source_code,
    'encounter_has_no_supported_claim_match' as reason_code,
    'encounter has no claim under the approved appointment and patient rule'
        as reason_detail
from {{ ref('fct_unbilled_encounters') }}

union all

select
    exception_id,
    'duplicate_claim_identifier' as exception_type,
    'claim' as entity_type,
    claim_id as primary_identifier,
    patient_id as related_identifier,
    null::text as source_code,
    duplicate_rule as reason_code,
    duplicate_reason as reason_detail
from {{ ref('fct_duplicate_claims') }}

union all

select
    exception_id,
    exception_type,
    record_type as entity_type,
    record_id as primary_identifier,
    claim_id as related_identifier,
    source_code,
    validation_status as reason_code,
    validation_reason as reason_detail
from {{ ref('fct_code_mismatches') }}

union all

select
    exception_id,
    'incomplete_record' as exception_type,
    entity_type,
    primary_identifier,
    related_identifier,
    null::text as source_code,
    reason_code,
    concat('documented required field is missing: ', reason_code) as reason_detail
from {{ ref('fct_incomplete_records') }}
