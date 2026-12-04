with metrics as (
    select
        'missing_required_field_count'::text as metric_name,
        count(*)::bigint as metric_value,
        'documented required-field exceptions across encounters, claims, transactions, and procedures'::text
            as metric_definition
    from {{ ref('fct_incomplete_records') }}

    union all

    select
        'duplicate_claim_identifier_count',
        count(*)::bigint,
        'distinct claim identifiers appearing more than once in the raw claim source'
    from {{ ref('fct_duplicate_claims') }}

    union all

    select
        'duplicate_claim_participating_record_count',
        coalesce(sum(duplicate_record_count), 0)::bigint,
        'source claim rows participating in repeated source claim identifiers'
    from {{ ref('fct_duplicate_claims') }}

    union all

    select
        'invalid_reference_code_count',
        count(*) filter (where is_invalid_reference_code)::bigint,
        'code occurrences proven invalid only when system and applicable reference version are known'
    from {{ ref('int_claim_code_validation') }}

    union all

    select
        'unknown_code_system_count',
        count(*) filter (where validation_status = 'unknown_code_system')::bigint,
        'populated code occurrences that cannot be validly evaluated because the extract does not identify the code system'
    from {{ ref('int_claim_code_validation') }}

    union all

    select
        'reference_version_unavailable_count',
        count(*) filter (
            where validation_status in (
                'reference_version_unavailable', 'reference_date_unavailable'
            )
        )::bigint,
        'code occurrences lacking an applicable selected reference version or usable service date'
    from {{ ref('int_claim_code_validation') }}
)

select * from metrics
