with expected as (
    select
        coalesce(sum(charge_amount), 0)::numeric as gross_charge_amount,
        coalesce(sum(payment_amount), 0)::numeric as observed_net_collections
    from {{ ref('fct_financial_transactions') }}
),

actual as (
    select
        coalesce(sum(gross_charge_amount), 0)::numeric as gross_charge_amount,
        coalesce(sum(observed_net_collections), 0)::numeric
            as observed_net_collections
    from {{ ref('mart_executive_financial_trends') }}
),

failures as (
    select
        'gross_charge_total'::text as validation_name,
        expected.gross_charge_amount as expected_value,
        actual.gross_charge_amount as actual_value
    from expected cross join actual
    where expected.gross_charge_amount is distinct from actual.gross_charge_amount

    union all

    select
        'observed_net_collection_total',
        expected.observed_net_collections,
        actual.observed_net_collections
    from expected cross join actual
    where expected.observed_net_collections
        is distinct from actual.observed_net_collections
)

select * from failures
