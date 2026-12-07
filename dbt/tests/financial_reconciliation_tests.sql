with claim_balance_equation_failures as (
    select
        'claim_balance_equation' as validation_name,
        claim_id as record_id,
        calculated_outstanding_balance as actual_value,
        gross_charge_amount
            - payment_amount
            + transfer_in_amount
            - transfer_out_amount as expected_value
    from {{ ref('fct_accounts_receivable') }}
    where calculated_outstanding_balance is distinct from (
        gross_charge_amount
        - payment_amount
        + transfer_in_amount
        - transfer_out_amount
    )
),

reconciliation_difference_failures as (
    select
        'balance_reconciliation_difference' as validation_name,
        claim_id as record_id,
        balance_reconciliation_difference as actual_value,
        calculated_outstanding_balance - source_claim_outstanding_balance
            as expected_value
    from {{ ref('fct_accounts_receivable') }}
    where balance_reconciliation_difference is distinct from (
        calculated_outstanding_balance - source_claim_outstanding_balance
    )
),

transaction_sign_failures as (
    select
        'transaction_sign_convention' as validation_name,
        transaction_id as record_id,
        signed_financial_effect_amount as actual_value,
        case
            when transaction_category = 'charge' then charge_amount
            when transaction_category = 'payment' then -payment_amount
            when transaction_category = 'transfer_in' then transfer_in_amount
            when transaction_category = 'transfer_out' then -transfer_out_amount
            else 0::numeric
        end as expected_value
    from {{ ref('fct_financial_transactions') }}
    where signed_financial_effect_amount is distinct from (
        case
            when transaction_category = 'charge' then charge_amount
            when transaction_category = 'payment' then -payment_amount
            when transaction_category = 'transfer_in' then transfer_in_amount
            when transaction_category = 'transfer_out' then -transfer_out_amount
            else 0::numeric
        end
    )
)

select * from claim_balance_equation_failures
union all
select * from reconciliation_difference_failures
union all
select * from transaction_sign_failures
