with expected as (
    select
        count(*)::bigint as claim_count,
        coalesce(sum(gross_charge_amount), 0)::numeric as gross_charge_amount,
        coalesce(sum(payment_amount), 0)::numeric as payment_amount,
        coalesce(sum(eligible_outstanding_balance), 0)::numeric
            as eligible_outstanding_balance
    from {{ ref('fct_ar_aging') }}
),

actual as (
    select
        count(*)::bigint as claim_count,
        coalesce(sum(gross_charge_amount), 0)::numeric as gross_charge_amount,
        coalesce(sum(payment_amount), 0)::numeric as payment_amount,
        coalesce(sum(eligible_outstanding_balance), 0)::numeric
            as eligible_outstanding_balance
    from {{ ref('mart_ar_aging_detail') }}
),

bucket_actual as (
    select
        coalesce(sum(eligible_outstanding_balance), 0)::numeric
            as eligible_outstanding_balance
    from {{ ref('mart_ar_aging_detail') }}
    where is_open_ar
      and days_in_ar is not null
      and ar_aging_bucket in ('0_30', '31_60', '61_90', '90_plus')
),

failures as (
    select
        'claim_count'::text as validation_name,
        expected.claim_count::numeric as expected_value,
        actual.claim_count::numeric as actual_value
    from expected cross join actual
    where expected.claim_count is distinct from actual.claim_count

    union all

    select 'gross_charge_amount', expected.gross_charge_amount,
        actual.gross_charge_amount
    from expected cross join actual
    where expected.gross_charge_amount is distinct from actual.gross_charge_amount

    union all

    select 'payment_amount', expected.payment_amount, actual.payment_amount
    from expected cross join actual
    where expected.payment_amount is distinct from actual.payment_amount

    union all

    select 'eligible_outstanding_balance',
        expected.eligible_outstanding_balance,
        actual.eligible_outstanding_balance
    from expected cross join actual
    where expected.eligible_outstanding_balance
        is distinct from actual.eligible_outstanding_balance

    union all

    select 'aging_bucket_total', expected.eligible_outstanding_balance,
        bucket_actual.eligible_outstanding_balance
    from expected cross join bucket_actual
    where expected.eligible_outstanding_balance
        is distinct from bucket_actual.eligible_outstanding_balance
)

select * from failures
