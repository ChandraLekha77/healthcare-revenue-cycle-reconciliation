with encounter_matching as (
    select
        max(matched_encounter_count)::bigint as numerator,
        max(eligible_encounter_count)::bigint as denominator,
        max(encounter_claim_match_rate)::numeric as metric_value
    from {{ ref('int_encounter_claim_matching') }}
),

claim_transaction_matching as (
    select
        max(matched_claim_count)::bigint as numerator,
        max(eligible_claim_count)::bigint as denominator,
        max(claim_transaction_match_rate)::numeric as metric_value
    from {{ ref('int_claim_payment_matching') }}
),

exception_counts as (
    select exception_type, count(*)::bigint as exception_count
    from {{ ref('fct_reconciliation_exceptions') }}
    group by exception_type
),

summary_metrics as (
    select
        'matching'::text as metric_category,
        'encounter_to_claim_match_rate'::text as metric_name,
        numerator,
        denominator,
        metric_value,
        'distinct matched encounters divided by all eligible encounters'::text
            as metric_definition
    from encounter_matching

    union all

    select
        'matching',
        'claim_to_transaction_match_rate',
        numerator,
        denominator,
        metric_value,
        'distinct claims with at least one linked transaction divided by all eligible claims'
    from claim_transaction_matching

    union all

    select
        'exceptions',
        'total_exception_count',
        coalesce(sum(exception_count), 0)::bigint,
        null::bigint,
        coalesce(sum(exception_count), 0)::numeric,
        'all rows in the unified reconciliation exception model'
    from exception_counts

    union all

    select
        'exceptions',
        concat('exception_count__', exception_type),
        exception_count,
        null::bigint,
        exception_count::numeric,
        concat('exception rows classified as ', exception_type)
    from exception_counts
)

select * from summary_metrics
