with expected as (
    select
        count(*)::bigint as eligible_claim_count,
        coalesce(sum(eligible_outstanding_balance), 0)::numeric
            as eligible_outstanding_balance
    from {{ ref('fct_ar_aging') }}
    where is_open_ar
      and days_in_ar is not null
),

actual as (
    select
        coalesce(sum(claim_count), 0)::bigint as bucket_claim_count,
        coalesce(sum(outstanding_balance), 0)::numeric
            as bucket_outstanding_balance
    from {{ ref('mart_ar_aging_by_payer') }}
),

total_mismatch as (
    select
        'eligible_population_total'::text as validation_name,
        expected.eligible_outstanding_balance as expected_value,
        actual.bucket_outstanding_balance as actual_value
    from expected cross join actual
    where expected.eligible_outstanding_balance
        is distinct from actual.bucket_outstanding_balance

    union all

    select
        'eligible_claim_count',
        expected.eligible_claim_count::numeric,
        actual.bucket_claim_count::numeric
    from expected cross join actual
    where expected.eligible_claim_count is distinct from actual.bucket_claim_count
),

duplicate_bucket_groups as (
    select
        'duplicate_payer_bucket_group' as validation_name,
        1::numeric as expected_value,
        count(*)::numeric as actual_value
    from {{ ref('mart_ar_aging_by_payer') }}
    group by payer_basis_id, ar_aging_bucket
    having count(*) > 1
)

select * from total_mismatch
union all
select * from duplicate_bucket_groups
