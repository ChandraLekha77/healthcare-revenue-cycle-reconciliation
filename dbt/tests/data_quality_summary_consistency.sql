with expected as (
    select 'missing_required_field_count'::text as metric_name, count(*)::bigint as metric_value
    from {{ ref('fct_incomplete_records') }}
    union all
    select 'duplicate_claim_identifier_count', count(*)::bigint
    from {{ ref('fct_duplicate_claims') }}
    union all
    select 'duplicate_claim_participating_record_count', coalesce(sum(duplicate_record_count), 0)::bigint
    from {{ ref('fct_duplicate_claims') }}
    union all
    select 'invalid_reference_code_count', count(*) filter (where is_invalid_reference_code)::bigint
    from {{ ref('int_claim_code_validation') }}
    union all
    select 'unknown_code_system_count', count(*) filter (where validation_status = 'unknown_code_system')::bigint
    from {{ ref('int_claim_code_validation') }}
    union all
    select 'reference_version_unavailable_count', count(*) filter (
        where validation_status in ('reference_version_unavailable', 'reference_date_unavailable')
    )::bigint
    from {{ ref('int_claim_code_validation') }}
),

actual as (
    select metric_name, metric_value
    from {{ ref('data_quality_summary') }}
)

select
    coalesce(expected.metric_name, actual.metric_name) as metric_name,
    expected.metric_value as expected_value,
    actual.metric_value as actual_value
from expected
full outer join actual using (metric_name)
where expected.metric_value is distinct from actual.metric_value
