{{ config(materialized='table') }}

select
    transaction_id,
    claim_id,
    charge_id,
    patient_id,
    transaction_type,
    case
        when transaction_type = 'CHARGE' then 'charge'
        when transaction_type = 'PAYMENT' then 'payment'
        when transaction_type = 'TRANSFERIN' then 'transfer_in'
        when transaction_type = 'TRANSFEROUT' then 'transfer_out'
        else 'other_unclassified'
    end as transaction_category,
    amount as source_amount,
    payments_component as source_payment_component,
    adjustments_component as source_adjustment_component,
    transfers_component as source_transfer_component,
    outstanding_component as source_outstanding_component,
    case when transaction_type = 'CHARGE' then amount end as charge_amount,
    case when transaction_type = 'PAYMENT' then payments_component end
        as payment_amount,
    case when transaction_type = 'TRANSFERIN' then transfers_component end
        as transfer_in_amount,
    case when transaction_type = 'TRANSFEROUT' then transfers_component end
        as transfer_out_amount,
    case
        when adjustments_component is not null
         and adjustments_component <> 0 then adjustments_component
    end as unclassified_adjustment_amount,
    null::numeric as contractual_adjustment_amount,
    null::numeric as write_off_amount,
    case
        when transaction_type = 'CHARGE' then amount
        when transaction_type = 'PAYMENT' then -payments_component
        when transaction_type = 'TRANSFERIN' then transfers_component
        when transaction_type = 'TRANSFEROUT' then -transfers_component
        else 0::numeric
    end as signed_financial_effect_amount,
    adjustments_component is not null and adjustments_component <> 0
        as has_unclassified_adjustment_activity,
    transaction_type not in ('CHARGE', 'PAYMENT', 'TRANSFERIN', 'TRANSFEROUT')
        as has_unclassified_transaction_type,
    method,
    from_at,
    to_at,
    place_of_service,
    procedure_code,
    units,
    appointment_id,
    patient_insurance_id,
    fee_schedule_id,
    provider_id,
    source_filename,
    source_row_number,
    load_id,
    loaded_at_utc
from {{ ref('fct_claims_transactions') }}
