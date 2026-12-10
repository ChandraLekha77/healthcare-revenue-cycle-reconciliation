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
),

transaction_component_totals as (
    select
        'charge_total'::text as component_name,
        sum(charge_amount)::numeric as transaction_value
    from {{ ref('fct_financial_transactions') }}

    union all

    select 'payment_total', sum(payment_amount)::numeric
    from {{ ref('fct_financial_transactions') }}

    union all

    select 'unclassified_adjustment_total',
        coalesce(sum(unclassified_adjustment_amount), 0)::numeric
    from {{ ref('fct_financial_transactions') }}

    union all

    select 'transfer_in_total', sum(transfer_in_amount)::numeric
    from {{ ref('fct_financial_transactions') }}

    union all

    select 'transfer_out_total', sum(transfer_out_amount)::numeric
    from {{ ref('fct_financial_transactions') }}
),

claim_component_totals as (
    select 'charge_total'::text as component_name,
        sum(gross_charge_amount)::numeric as claim_value
    from {{ ref('fct_claim_reconciliation') }}

    union all

    select 'payment_total', sum(payment_amount)::numeric
    from {{ ref('fct_claim_reconciliation') }}

    union all

    select 'unclassified_adjustment_total',
        sum(unclassified_adjustment_amount)::numeric
    from {{ ref('fct_claim_reconciliation') }}

    union all

    select 'transfer_in_total', sum(transfer_in_amount)::numeric
    from {{ ref('fct_claim_reconciliation') }}

    union all

    select 'transfer_out_total', sum(transfer_out_amount)::numeric
    from {{ ref('fct_claim_reconciliation') }}
),

component_total_failures as (
    select
        concat('component_total:', transaction.component_name)
            as validation_name,
        'all_claims'::text as record_id,
        claim.claim_value as actual_value,
        transaction.transaction_value as expected_value
    from transaction_component_totals as transaction
    inner join claim_component_totals as claim using (component_name)
    where transaction.transaction_value is distinct from claim.claim_value
),

claim_reconciliation_failures as (
    select
        'claim_reconciliation_equation' as validation_name,
        claim_id as record_id,
        supported_equation_balance as actual_value,
        calculated_outstanding_balance as expected_value
    from {{ ref('fct_claim_reconciliation') }}
    where supported_equation_difference <> 0
),

fee_comparison_failures as (
    select
        'ineligible_fee_comparison_has_variance' as validation_name,
        comparison_id as record_id,
        payment_variance_amount as actual_value,
        null::numeric as expected_value
    from {{ ref('fct_underpayments') }}
    where comparison_status <> 'comparison_eligible'
      and (
          expected_reference_amount is not null
          or actual_payment_amount is not null
          or payment_variance_amount is not null
          or potential_payment_variance
      )
),

leakage_amount_failures as (
    select
        'invalid_revenue_leakage_amount' as validation_name,
        leakage_id as record_id,
        revenue_leakage_amount as actual_value,
        0::numeric as expected_value
    from {{ ref('fct_revenue_leakage') }}
    where revenue_leakage_amount < 0
)

select * from claim_balance_equation_failures
union all
select * from reconciliation_difference_failures
union all
select * from transaction_sign_failures
union all
select * from component_total_failures
union all
select * from claim_reconciliation_failures
union all
select * from fee_comparison_failures
union all
select * from leakage_amount_failures
