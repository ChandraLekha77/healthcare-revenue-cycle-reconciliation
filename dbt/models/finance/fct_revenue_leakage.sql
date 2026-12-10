{{ config(materialized='table') }}

with potential_unbilled as (
    select
        concat('potential_unbilled:', unbilled.encounter_id) as leakage_id,
        'potential_unbilled_encounter'::text as leakage_category,
        'encounter'::text as entity_type,
        unbilled.encounter_id as entity_id,
        unbilled.patient_id,
        unbilled.payer_id,
        unbilled.encounter_start_at as event_at,
        encounter.total_claim_cost::numeric as source_reference_amount,
        case
            when encounter.total_claim_cost >= 0
                then encounter.total_claim_cost::numeric
        end as revenue_leakage_amount,
        'synthetic_encounter_total_claim_cost'::text as amount_basis,
        'review_required_not_proven_billable_revenue'::text as review_status
    from {{ ref('fct_unbilled_encounters') }} as unbilled
    inner join {{ ref('fct_encounters') }} as encounter using (encounter_id)
),

positive_claim_balances as (
    select
        concat('claim_balance:', claim_id) as leakage_id,
        case
            when payment_balance_status = 'unpaid_positive_balance'
                then 'unpaid_claim_balance'
            else 'partially_paid_claim_balance'
        end as leakage_category,
        'claim'::text as entity_type,
        claim_id as entity_id,
        patient_id,
        primary_patient_insurance_id as payer_id,
        service_at as event_at,
        calculated_outstanding_balance as source_reference_amount,
        eligible_positive_balance as revenue_leakage_amount,
        'supported_claim_balance_equation'::text as amount_basis,
        'review_required_not_realized_revenue_loss'::text as review_status
    from {{ ref('fct_claim_reconciliation') }}
    where payment_balance_status in (
        'unpaid_positive_balance', 'partially_paid_positive_balance'
    )
)

select * from potential_unbilled
union all
select * from positive_claim_balances
