with expected_payments as (
    select
        coalesce(sum(payment_amount), 0)::numeric as payment_amount
    from {{ ref('mart_payer_mix') }}
),

expected_outstanding as (
    select
        coalesce(sum(outstanding_balance), 0)::numeric as outstanding_balance
    from {{ ref('mart_ar_aging_by_payer') }}
),

actual as (
    select
        coalesce(sum(payment_amount), 0)::numeric as payment_amount,
        coalesce(sum(outstanding_balance), 0)::numeric as outstanding_balance,
        count(*) filter (
            where denial_count is not null or denied_amount is not null
        ) as unsupported_denial_value_count,
        count(*) filter (
            where potential_variance_status
                = 'unavailable_no_comparable_fee_schedule_records'
              and (
                  potential_variance_count is not null
                  or potential_payment_variance_amount is not null
              )
        ) as unsupported_variance_value_count
    from {{ ref('mart_payer_performance') }}
),

failures as (
    select
        'payer_payment_total'::text as validation_name,
        expected_payments.payment_amount as expected_value,
        actual.payment_amount as actual_value
    from expected_payments cross join actual
    where expected_payments.payment_amount is distinct from actual.payment_amount

    union all

    select
        'payer_outstanding_total',
        expected_outstanding.outstanding_balance,
        actual.outstanding_balance
    from expected_outstanding cross join actual
    where expected_outstanding.outstanding_balance
        is distinct from actual.outstanding_balance

    union all

    select
        'unsupported_denial_values', 0::numeric,
        actual.unsupported_denial_value_count::numeric
    from actual
    where actual.unsupported_denial_value_count > 0

    union all

    select
        'unsupported_variance_values', 0::numeric,
        actual.unsupported_variance_value_count::numeric
    from actual
    where actual.unsupported_variance_value_count > 0
)

select * from failures
