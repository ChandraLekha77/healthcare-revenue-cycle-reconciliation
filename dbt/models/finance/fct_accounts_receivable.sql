{{ config(materialized='table') }}

with transaction_totals as (
    select
        claim_id,
        count(*) as transaction_count,
        count(*) filter (where transaction_category = 'charge')
            as charge_transaction_count,
        count(*) filter (where transaction_category = 'payment')
            as payment_transaction_count,
        coalesce(sum(charge_amount), 0)::numeric as gross_charge_amount,
        coalesce(sum(payment_amount), 0)::numeric as payment_amount,
        coalesce(sum(transfer_in_amount), 0)::numeric as transfer_in_amount,
        coalesce(sum(transfer_out_amount), 0)::numeric as transfer_out_amount,
        coalesce(sum(unclassified_adjustment_amount), 0)::numeric
            as unclassified_adjustment_amount,
        coalesce(sum(signed_financial_effect_amount), 0)::numeric
            as calculated_outstanding_balance,
        bool_or(has_unclassified_adjustment_activity)
            as has_unclassified_adjustment_activity,
        bool_or(has_unclassified_transaction_type)
            as has_unclassified_transaction_type,
        min(from_at) as first_transaction_at,
        max(from_at) as last_transaction_at
    from {{ ref('fct_financial_transactions') }}
    group by claim_id
),

claim_balances as (
    select
        claim.claim_id,
        claim.patient_id,
        claim.provider_id,
        claim.primary_patient_insurance_id,
        claim.secondary_patient_insurance_id,
        claim.service_at,
        coalesce(transaction_totals.transaction_count, 0) as transaction_count,
        coalesce(transaction_totals.charge_transaction_count, 0)
            as charge_transaction_count,
        coalesce(transaction_totals.payment_transaction_count, 0)
            as payment_transaction_count,
        coalesce(transaction_totals.gross_charge_amount, 0)
            as gross_charge_amount,
        coalesce(transaction_totals.payment_amount, 0) as payment_amount,
        coalesce(transaction_totals.transfer_in_amount, 0)
            as transfer_in_amount,
        coalesce(transaction_totals.transfer_out_amount, 0)
            as transfer_out_amount,
        coalesce(transaction_totals.unclassified_adjustment_amount, 0)
            as unclassified_adjustment_amount,
        coalesce(transaction_totals.calculated_outstanding_balance, 0)
            as calculated_outstanding_balance,
        case
            when claim.outstanding_1 is null
             and claim.outstanding_2 is null
             and claim.outstanding_patient is null then null
            else coalesce(claim.outstanding_1, 0)
               + coalesce(claim.outstanding_2, 0)
               + coalesce(claim.outstanding_patient, 0)
        end as source_claim_outstanding_balance,
        coalesce(transaction_totals.has_unclassified_adjustment_activity, false)
            as has_unclassified_adjustment_activity,
        coalesce(transaction_totals.has_unclassified_transaction_type, false)
            as has_unclassified_transaction_type,
        transaction_totals.first_transaction_at,
        transaction_totals.last_transaction_at
    from {{ ref('fct_claims') }} as claim
    left join transaction_totals using (claim_id)
)

select
    *,
    calculated_outstanding_balance - source_claim_outstanding_balance
        as balance_reconciliation_difference,
    case
        when source_claim_outstanding_balance is null
            then 'source_balance_unavailable'
        when has_unclassified_adjustment_activity
            then 'unsupported_adjustment_activity_review'
        when has_unclassified_transaction_type
            then 'unclassified_transaction_type_review'
        when calculated_outstanding_balance < -0.01
            then 'negative_calculated_balance_review'
        when abs(
            calculated_outstanding_balance - source_claim_outstanding_balance
        ) <= 0.01 then 'reconciled_within_tolerance'
        else 'balance_mismatch_review'
    end as balance_reconciliation_status,
    0.01::numeric as reconciliation_tolerance
from claim_balances
