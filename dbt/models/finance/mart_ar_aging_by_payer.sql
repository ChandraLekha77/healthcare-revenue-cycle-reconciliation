{{ config(materialized='table') }}

with eligible_claims as (
    select
        aging.claim_id,
        aging.primary_patient_insurance_id as payer_basis_id,
        coalesce(payer.payer_name, 'UNMAPPED_PRIMARY_INSURANCE_ID')
            as payer_name,
        payer.payer_id is not null as payer_reference_matched,
        aging.reporting_as_of_date,
        aging.ar_aging_bucket,
        aging.eligible_outstanding_balance
    from {{ ref('fct_ar_aging') }} as aging
    left join {{ ref('dim_payers') }} as payer
        on aging.primary_patient_insurance_id = payer.payer_id
    where aging.is_open_ar
      and aging.days_in_ar is not null
),

bucket_totals as (
    select
        payer_basis_id,
        payer_name,
        payer_reference_matched,
        reporting_as_of_date,
        ar_aging_bucket,
        count(distinct claim_id) as claim_count,
        sum(eligible_outstanding_balance)::numeric as outstanding_balance
    from eligible_claims
    group by
        payer_basis_id,
        payer_name,
        payer_reference_matched,
        reporting_as_of_date,
        ar_aging_bucket
)

select
    *,
    sum(outstanding_balance) over ()::numeric
        as total_eligible_outstanding_balance,
    outstanding_balance
        / nullif(sum(outstanding_balance) over (), 0) as outstanding_balance_share,
    'claim_primary_insurance_outstanding_balance_basis' as payer_attribution_basis
from bucket_totals
