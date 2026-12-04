select
    concat('duplicate_claim:', claim_id) as exception_id,
    claim_id,
    patient_id,
    service_at,
    source_duplicate_count as duplicate_record_count,
    source_filename,
    source_row_number as retained_source_row_number,
    load_id,
    loaded_at_utc,
    'repeated_source_claim_identifier' as duplicate_rule,
    'same claim_id appears more than once in the raw claim source' as duplicate_reason,
    'review_required_not_automatically_duplicate_business_claim' as review_classification
from {{ ref('stg_claims') }}
where source_duplicate_count > 1
