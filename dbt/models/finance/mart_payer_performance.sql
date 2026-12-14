{{ config(materialized='table') }}

with payer_claims as (
    select
        accounts_receivable.claim_id,
        accounts_receivable.primary_patient_insurance_id as payer_basis_id,
        coalesce(payer.payer_name, 'UNMAPPED_PRIMARY_INSURANCE_ID')
            as payer_name,
        payer.payer_id is not null as payer_reference_matched,
        accounts_receivable.service_at,
        accounts_receivable.payment_amount
    from {{ ref('fct_accounts_receivable') }} as accounts_receivable
    left join {{ ref('dim_payers') }} as payer
        on accounts_receivable.primary_patient_insurance_id = payer.payer_id
),

first_payments as (
    select
        claim_id,
        min(from_at) as first_payment_at
    from {{ ref('fct_financial_transactions') }}
    where transaction_category = 'payment'
      and payment_amount > 0
      and from_at is not null
    group by claim_id
),

payment_speed as (
    select
        payer_claims.payer_basis_id,
        payer_claims.payer_name,
        payer_claims.payer_reference_matched,
        count(*) filter (
            where first_payments.first_payment_at is not null
        ) as paid_claim_count,
        count(*) filter (
            where first_payments.first_payment_at::date
                >= payer_claims.service_at::date
        ) as payment_speed_eligible_claim_count,
        avg(
            first_payments.first_payment_at::date
                - payer_claims.service_at::date
        ) filter (
            where first_payments.first_payment_at::date
                >= payer_claims.service_at::date
        )::numeric as average_payment_days
    from payer_claims
    left join first_payments using (claim_id)
    group by
        payer_claims.payer_basis_id,
        payer_claims.payer_name,
        payer_claims.payer_reference_matched
),

outstanding_balances as (
    select
        payer_basis_id,
        sum(outstanding_balance)::numeric as outstanding_balance,
        sum(claim_count)::bigint as open_ar_claim_count,
        max(reporting_as_of_date) as reporting_as_of_date
    from {{ ref('mart_ar_aging_by_payer') }}
    group by payer_basis_id
),

comparison_summary as (
    select
        claim.primary_patient_insurance_id as payer_basis_id,
        count(*) filter (
            where comparison.comparison_status = 'comparison_eligible'
        ) as comparable_procedure_count,
        count(*) filter (
            where comparison.comparison_status = 'comparison_eligible'
              and comparison.potential_payment_variance
        ) as potential_variance_count,
        sum(comparison.expected_reference_amount) filter (
            where comparison.comparison_status = 'comparison_eligible'
        )::numeric as expected_reference_amount,
        sum(comparison.actual_payment_amount) filter (
            where comparison.comparison_status = 'comparison_eligible'
        )::numeric as actual_comparable_payment_amount,
        sum(comparison.payment_variance_amount) filter (
            where comparison.comparison_status = 'comparison_eligible'
        )::numeric as potential_payment_variance_amount
    from {{ ref('fct_underpayments') }} as comparison
    left join {{ ref('fct_claims') }} as claim using (claim_id)
    group by claim.primary_patient_insurance_id
)

select
    concat(
        'payer:',
        coalesce(payment_speed.payer_basis_id::text, 'UNMAPPED_NULL')
    ) as payer_performance_key,
    payment_speed.payer_basis_id,
    payment_speed.payer_name,
    payment_speed.payer_reference_matched,
    payer_mix.claim_count,
    payer_mix.payment_amount,
    payer_mix.total_payment_amount,
    payer_mix.payer_mix_rate,
    payer_mix.payer_mix_basis,
    coalesce(outstanding_balances.open_ar_claim_count, 0)
        as open_ar_claim_count,
    coalesce(outstanding_balances.outstanding_balance, 0::numeric)
        as outstanding_balance,
    outstanding_balances.reporting_as_of_date,
    payment_speed.paid_claim_count,
    payment_speed.payment_speed_eligible_claim_count,
    payment_speed.average_payment_days,
    case
        when payment_speed.payment_speed_eligible_claim_count = 0
            then 'unavailable_no_chronologically_valid_paid_claims'
        when payment_speed.payment_speed_eligible_claim_count
            < payment_speed.paid_claim_count
            then 'partial_excludes_missing_or_negative_intervals'
        else 'available_service_to_first_payment_proxy'
    end as payment_speed_status,
    case
        when coalesce(comparison_summary.comparable_procedure_count, 0) = 0
            then null
        else comparison_summary.potential_variance_count
    end as potential_variance_count,
    comparison_summary.expected_reference_amount,
    comparison_summary.actual_comparable_payment_amount,
    comparison_summary.potential_payment_variance_amount,
    case
        when coalesce(comparison_summary.comparable_procedure_count, 0) = 0
            then 'unavailable_no_comparable_fee_schedule_records'
        else 'available_review_indicator_not_contractual_underpayment'
    end as potential_variance_status,
    null::bigint as denial_count,
    null::numeric as denied_amount,
    'unavailable_missing_denial_status_and_amount' as denial_status,
    'claim_primary_insurance_attribution' as payer_attribution_basis
from payment_speed
left join {{ ref('mart_payer_mix') }} as payer_mix
    on payment_speed.payer_basis_id is not distinct from payer_mix.payer_basis_id
   and payment_speed.payer_name = payer_mix.payer_name
   and payment_speed.payer_reference_matched = payer_mix.payer_reference_matched
left join outstanding_balances
    on payment_speed.payer_basis_id
        is not distinct from outstanding_balances.payer_basis_id
left join comparison_summary
    on payment_speed.payer_basis_id
        is not distinct from comparison_summary.payer_basis_id
