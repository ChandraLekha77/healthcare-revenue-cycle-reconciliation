{{ config(materialized='view') }}

with encounter_claims as (
    select
        encounter.encounter_id,
        count(claim.claim_id) as matched_claim_count,
        array_agg(claim.claim_id order by claim.claim_id)
            filter (where claim.claim_id is not null) as matched_claim_ids,
        count(claim.claim_id) filter (
            where claim.provider_id is not null
              and encounter.provider_id is not null
              and claim.provider_id <> encounter.provider_id
        ) as provider_mismatch_count,
        count(claim.claim_id) filter (
            where claim.service_at is not null
              and claim.service_at <> encounter.encounter_start_at
        ) as service_timestamp_mismatch_count
    from {{ ref('fct_encounters') }} as encounter
    left join {{ ref('fct_claims') }} as claim
        on claim.appointment_id = encounter.encounter_id
       and claim.patient_id = encounter.patient_id
    group by encounter.encounter_id
),

classified as (
    select
        encounter.encounter_id,
        encounter.patient_id,
        encounter.provider_id,
        encounter.payer_id,
        encounter.encounter_start_at,
        encounter.encounter_stop_at,
        encounter.encounter_class,
        encounter_claims.matched_claim_count,
        encounter_claims.matched_claim_ids,
        encounter_claims.provider_mismatch_count,
        encounter_claims.service_timestamp_mismatch_count,
        case
            when encounter_claims.matched_claim_count = 0 then 'unmatched'
            when encounter_claims.matched_claim_count = 1 then 'matched_single_claim'
            else 'matched_multiple_claims_review'
        end as encounter_claim_match_status,
        'appointment_id_equals_encounter_id_with_patient_validation'
            as encounter_claim_match_method
    from {{ ref('fct_encounters') }} as encounter
    inner join encounter_claims
        on encounter.encounter_id = encounter_claims.encounter_id
),

summary as (
    select
        count(*) as eligible_encounter_count,
        count(*) filter (where matched_claim_count > 0) as matched_encounter_count,
        count(*) filter (where matched_claim_count = 0) as unmatched_encounter_count,
        count(*) filter (where matched_claim_count > 1) as multiple_claim_encounter_count
    from classified
)

select
    classified.*,
    summary.eligible_encounter_count,
    summary.matched_encounter_count,
    summary.unmatched_encounter_count,
    summary.multiple_claim_encounter_count,
    summary.matched_encounter_count::numeric
        / nullif(summary.eligible_encounter_count, 0) as encounter_claim_match_rate
from classified
cross join summary
