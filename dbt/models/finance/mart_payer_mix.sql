{{ config(materialized='table') }}

with payer_payments as (
    select
        accounts_receivable.primary_patient_insurance_id as payer_basis_id,
        coalesce(payer.payer_name, 'UNMAPPED_PRIMARY_INSURANCE_ID')
            as payer_name,
        payer.payer_id is not null as payer_reference_matched,
        count(distinct accounts_receivable.claim_id) as claim_count,
        sum(accounts_receivable.payment_amount)::numeric as payment_amount
    from {{ ref('fct_accounts_receivable') }} as accounts_receivable
    left join {{ ref('dim_payers') }} as payer
        on accounts_receivable.primary_patient_insurance_id = payer.payer_id
    group by
        accounts_receivable.primary_patient_insurance_id,
        coalesce(payer.payer_name, 'UNMAPPED_PRIMARY_INSURANCE_ID'),
        payer.payer_id is not null
),

with_totals as (
    select
        *,
        sum(payment_amount) over ()::numeric as total_payment_amount
    from payer_payments
)

select
    payer_basis_id,
    payer_name,
    payer_reference_matched,
    claim_count,
    payment_amount,
    total_payment_amount,
    payment_amount / nullif(total_payment_amount, 0) as payer_mix_rate,
    'claim_primary_insurance_payment_basis' as payer_mix_basis
from with_totals
