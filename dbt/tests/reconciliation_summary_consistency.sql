with expected as (
    select
        'encounter_to_claim_match_rate'::text as metric_name,
        max(encounter_claim_match_rate)::numeric as metric_value
    from {{ ref('int_encounter_claim_matching') }}

    union all

    select
        'claim_to_transaction_match_rate',
        max(claim_transaction_match_rate)::numeric
    from {{ ref('int_claim_payment_matching') }}

    union all

    select
        'total_exception_count',
        count(*)::numeric
    from {{ ref('fct_reconciliation_exceptions') }}

    union all

    select
        concat('exception_count__', exception_type),
        count(*)::numeric
    from {{ ref('fct_reconciliation_exceptions') }}
    group by exception_type
),

actual as (
    select metric_name, metric_value
    from {{ ref('reconciliation_summary') }}
),

mismatches as (
    select
        coalesce(expected.metric_name, actual.metric_name) as metric_name,
        expected.metric_value as expected_value,
        actual.metric_value as actual_value
    from expected
    full outer join actual using (metric_name)
    where expected.metric_value is distinct from actual.metric_value
)

select * from mismatches
