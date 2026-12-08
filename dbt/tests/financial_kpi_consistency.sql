with expected_available as (
    select
        'gross_charges'::text as metric_name,
        sum(gross_charge_amount)::numeric as expected_value
    from {{ ref('fct_accounts_receivable') }}

    union all

    select
        'observed_net_collections',
        sum(payment_amount)::numeric
    from {{ ref('fct_accounts_receivable') }}

    union all

    select
        'gross_collection_rate',
        sum(payment_amount)::numeric / nullif(sum(gross_charge_amount), 0)
    from {{ ref('fct_accounts_receivable') }}
),

actual_available as (
    select metric_name, metric_value
    from {{ ref('mart_financial_kpis') }}
    where metric_name in (
        'gross_charges', 'observed_net_collections', 'gross_collection_rate'
    )
),

available_mismatches as (
    select
        coalesce(expected.metric_name, actual.metric_name) as metric_name,
        expected.expected_value,
        actual.metric_value as actual_value
    from expected_available as expected
    full outer join actual_available as actual using (metric_name)
    where expected.expected_value is distinct from actual.metric_value
),

unavailable_metric_failures as (
    select
        metric_name,
        null::numeric as expected_value,
        metric_value as actual_value
    from {{ ref('mart_financial_kpis') }}
    where metric_name in ('net_collection_rate', 'denial_rate', 'write_off_rate')
      and metric_value is not null
),

payer_mix_failure as (
    select
        'payer_mix_rate_total' as metric_name,
        1::numeric as expected_value,
        sum(payer_mix_rate)::numeric as actual_value
    from {{ ref('mart_payer_mix') }}
    having abs(sum(payer_mix_rate) - 1) > 0.000001
)

select * from available_mismatches
union all
select * from unavailable_metric_failures
union all
select * from payer_mix_failure
