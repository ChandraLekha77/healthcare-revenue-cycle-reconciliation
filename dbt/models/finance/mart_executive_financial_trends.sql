{{ config(materialized='table') }}

with monthly_payer_totals as (
    select
        date_trunc('month', transaction.from_at)::date as reporting_month,
        claim.primary_patient_insurance_id as payer_basis_id,
        coalesce(payer.payer_name, 'UNMAPPED_PRIMARY_INSURANCE_ID')
            as payer_name,
        payer.payer_id is not null as payer_reference_matched,
        count(*) filter (
            where transaction.transaction_category = 'charge'
        ) as charge_transaction_count,
        count(*) filter (
            where transaction.transaction_category = 'payment'
        ) as payment_transaction_count,
        coalesce(sum(transaction.charge_amount), 0)::numeric
            as gross_charge_amount,
        coalesce(sum(transaction.payment_amount), 0)::numeric
            as observed_net_collections,
        bool_or(transaction.has_unclassified_transaction_type)
            as has_unclassified_transaction_type
    from {{ ref('fct_financial_transactions') }} as transaction
    inner join {{ ref('fct_claims') }} as claim using (claim_id)
    left join {{ ref('dim_payers') }} as payer
        on claim.primary_patient_insurance_id = payer.payer_id
    group by
        date_trunc('month', transaction.from_at)::date,
        claim.primary_patient_insurance_id,
        coalesce(payer.payer_name, 'UNMAPPED_PRIMARY_INSURANCE_ID'),
        payer.payer_id is not null
)

select
    *,
    max(reporting_month) over () as latest_reporting_month,
    reporting_month >= (
        max(reporting_month) over () - interval '35 months'
    )::date as is_latest_36_months,
    observed_net_collections / nullif(gross_charge_amount, 0)
        as gross_collection_rate,
    null::numeric as net_collection_rate,
    'unavailable_missing_contractual_adjustments'
        as net_collection_rate_status,
    'transaction_month_claim_primary_insurance_basis'
        as trend_attribution_basis
from monthly_payer_totals
