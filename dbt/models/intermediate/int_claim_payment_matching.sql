{{ config(materialized='view') }}

with transaction_aggregates as (
    select
        claim_id,
        count(*) as transaction_count,
        count(*) filter (where transaction_type = 'CHARGE') as charge_transaction_count,
        count(*) filter (where transaction_type = 'PAYMENT') as payment_transaction_count,
        count(*) filter (where transaction_type = 'TRANSFERIN')
            as transfer_in_transaction_count,
        count(*) filter (where transaction_type = 'TRANSFEROUT')
            as transfer_out_transaction_count,
        count(*) filter (
            where transaction_type not in ('CHARGE', 'PAYMENT', 'TRANSFERIN', 'TRANSFEROUT')
               or transaction_type is null
        ) as other_transaction_count,
        sum(amount) filter (where transaction_type = 'CHARGE') as source_charge_amount,
        sum(payments_component) as source_payment_component_amount,
        sum(adjustments_component) as source_adjustment_component_amount,
        sum(transfers_component) as source_transfer_component_amount,
        count(*) filter (where adjustments_component is not null) as adjustment_component_count,
        min(from_at) as first_transaction_at,
        max(to_at) as last_transaction_at
    from {{ ref('fct_claims_transactions') }}
    group by claim_id
),

classified as (
    select
        claim.claim_id,
        claim.patient_id,
        claim.service_at,
        coalesce(transaction_aggregates.transaction_count, 0) as transaction_count,
        coalesce(transaction_aggregates.charge_transaction_count, 0)
            as charge_transaction_count,
        coalesce(transaction_aggregates.payment_transaction_count, 0)
            as payment_transaction_count,
        coalesce(transaction_aggregates.transfer_in_transaction_count, 0)
            as transfer_in_transaction_count,
        coalesce(transaction_aggregates.transfer_out_transaction_count, 0)
            as transfer_out_transaction_count,
        coalesce(transaction_aggregates.other_transaction_count, 0)
            as other_transaction_count,
        transaction_aggregates.source_charge_amount,
        transaction_aggregates.source_payment_component_amount,
        transaction_aggregates.source_adjustment_component_amount,
        transaction_aggregates.source_transfer_component_amount,
        coalesce(transaction_aggregates.adjustment_component_count, 0)
            as adjustment_component_count,
        transaction_aggregates.first_transaction_at,
        transaction_aggregates.last_transaction_at,
        case
            when claim.outstanding_1 is null
             and claim.outstanding_2 is null
             and claim.outstanding_patient is null then null
            else coalesce(claim.outstanding_1, 0)
               + coalesce(claim.outstanding_2, 0)
               + coalesce(claim.outstanding_patient, 0)
        end as claim_reported_outstanding_amount,
        case
            when transaction_aggregates.claim_id is null then 'no_transactions'
            else 'matched_by_claim_id'
        end as claim_transaction_match_status,
        case
            when transaction_aggregates.claim_id is null then 'no_transactions'
            when transaction_aggregates.payment_transaction_count = 0
                then 'transactions_no_payment'
            when claim.outstanding_1 is null
             and claim.outstanding_2 is null
             and claim.outstanding_patient is null
                then 'payment_activity_outstanding_unknown'
            when coalesce(claim.outstanding_1, 0)
               + coalesce(claim.outstanding_2, 0)
               + coalesce(claim.outstanding_patient, 0) > 0
                then 'payment_activity_with_reported_outstanding'
            else 'payment_activity_no_reported_outstanding'
        end as payment_matching_status,
        coalesce(transaction_aggregates.transaction_count, 0) > 1
            as has_multiple_transactions
    from {{ ref('fct_claims') }} as claim
    left join transaction_aggregates
        on claim.claim_id = transaction_aggregates.claim_id
),

summary as (
    select
        count(*) as eligible_claim_count,
        count(*) filter (where transaction_count > 0) as matched_claim_count,
        count(*) filter (where transaction_count = 0) as no_transaction_claim_count,
        count(*) filter (where payment_transaction_count = 0) as no_payment_claim_count,
        count(*) filter (where transaction_count > 1) as multiple_transaction_claim_count
    from classified
)

select
    classified.*,
    summary.eligible_claim_count,
    summary.matched_claim_count,
    summary.no_transaction_claim_count,
    summary.no_payment_claim_count,
    summary.multiple_transaction_claim_count,
    summary.matched_claim_count::numeric
        / nullif(summary.eligible_claim_count, 0) as claim_transaction_match_rate
from classified
cross join summary
