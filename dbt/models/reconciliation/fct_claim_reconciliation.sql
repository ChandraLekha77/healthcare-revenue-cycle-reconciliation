{{ config(materialized='table') }}

select
    claim_id,
    patient_id,
    provider_id,
    primary_patient_insurance_id,
    service_at,
    transaction_count,
    charge_transaction_count,
    payment_transaction_count,
    gross_charge_amount,
    payment_amount,
    transfer_in_amount,
    transfer_out_amount,
    unclassified_adjustment_amount,
    calculated_outstanding_balance,
    source_claim_outstanding_balance,
    gross_charge_amount
        - payment_amount
        + transfer_in_amount
        - transfer_out_amount as supported_equation_balance,
    calculated_outstanding_balance - (
        gross_charge_amount
        - payment_amount
        + transfer_in_amount
        - transfer_out_amount
    ) as supported_equation_difference,
    balance_reconciliation_difference as source_balance_difference,
    balance_reconciliation_status as source_balance_reconciliation_status,
    has_unclassified_adjustment_activity,
    has_unclassified_transaction_type,
    case
        when calculated_outstanding_balance > 0.01
         and payment_amount = 0 then 'unpaid_positive_balance'
        when calculated_outstanding_balance > 0.01
         and payment_amount > 0 then 'partially_paid_positive_balance'
        when calculated_outstanding_balance < -0.01
            then 'negative_balance_review'
        else 'no_positive_balance'
    end as payment_balance_status,
    case
        when calculated_outstanding_balance > 0.01
            then calculated_outstanding_balance
        else 0::numeric
    end as eligible_positive_balance,
    reconciliation_tolerance
from {{ ref('fct_accounts_receivable') }}
