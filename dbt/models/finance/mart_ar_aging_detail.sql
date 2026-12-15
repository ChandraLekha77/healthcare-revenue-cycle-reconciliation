{{ config(materialized='table') }}

select
    aging.claim_id,
    aging.patient_id,
    aging.provider_id,
    aging.department_id,
    aging.patient_department_id,
    aging.primary_patient_insurance_id as payer_basis_id,
    coalesce(payer.payer_name, 'UNMAPPED_PRIMARY_INSURANCE_ID')
        as payer_name,
    payer.payer_id is not null as payer_reference_matched,
    aging.service_at,
    aging.reporting_as_of_date,
    aging.gross_charge_amount,
    aging.payment_amount,
    aging.calculated_outstanding_balance,
    aging.eligible_outstanding_balance,
    aging.days_in_ar,
    aging.ar_aging_bucket,
    case aging.ar_aging_bucket
        when '0_30' then 1
        when '31_60' then 2
        when '61_90' then 3
        when '90_plus' then 4
        when 'unknown_age' then 5
        when 'not_open_ar' then 6
    end as aging_bucket_sort_order,
    aging.is_open_ar,
    aging.balance_reconciliation_status,
    aging.provider_id is not null as provider_analysis_eligible,
    aging.department_id is not null as department_analysis_eligible,
    'claim_primary_insurance_outstanding_balance_basis'
        as payer_attribution_basis,
    'claim_provider_identifier_from_source_claim'
        as provider_attribution_basis,
    'claim_department_identifier_from_source_claim'
        as department_attribution_basis
from {{ ref('fct_ar_aging') }} as aging
left join {{ ref('dim_payers') }} as payer
    on aging.primary_patient_insurance_id = payer.payer_id
