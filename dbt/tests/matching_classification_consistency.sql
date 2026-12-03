with encounter_violations as (
    select
        'encounter' as record_type,
        encounter_id as record_id
    from {{ ref('int_encounter_claim_matching') }}
    where (matched_claim_count = 0 and encounter_claim_match_status <> 'unmatched')
       or (matched_claim_count = 1 and encounter_claim_match_status <> 'matched_single_claim')
       or (matched_claim_count > 1 and encounter_claim_match_status <> 'matched_multiple_claims_review')
       or encounter_claim_match_rate < 0
       or encounter_claim_match_rate > 1
),

claim_violations as (
    select
        'claim' as record_type,
        claim_id as record_id
    from {{ ref('int_claim_payment_matching') }}
    where (transaction_count = 0 and claim_transaction_match_status <> 'no_transactions')
       or (transaction_count > 0 and claim_transaction_match_status <> 'matched_by_claim_id')
       or (payment_transaction_count = 0 and transaction_count > 0
           and payment_matching_status <> 'transactions_no_payment')
       or (payment_transaction_count > 0 and payment_matching_status = 'transactions_no_payment')
       or claim_transaction_match_rate < 0
       or claim_transaction_match_rate > 1
)

select * from encounter_violations
union all
select * from claim_violations
