select
    encounter_id,
    patient_id,
    provider_id,
    payer_id,
    encounter_start_at,
    encounter_stop_at,
    encounter_class,
    matched_claim_count,
    encounter_claim_match_status,
    encounter_claim_match_method,
    eligible_encounter_count,
    unmatched_encounter_count,
    encounter_claim_match_rate,
    'potentially_unbilled_requires_review' as review_classification
from {{ ref('int_encounter_claim_matching') }}
where matched_claim_count = 0
