with typed as (
    select
        {{ clean_text('"Id"') }} as payer_id,
        {{ clean_text('"NAME"') }} as payer_name,
        {{ clean_text('"ADDRESS"') }} as address,
        {{ clean_text('"CITY"') }} as city,
        {{ normalize_code('"STATE_HEADQUARTERED"') }} as state_headquartered,
        {{ clean_text('"ZIP"') }} as postal_code,
        {{ clean_text('"PHONE"') }} as phone,
        {{ safe_numeric('"AMOUNT_COVERED"') }} as source_amount_covered,
        "AMOUNT_COVERED" as source_amount_covered_raw,
        {{ safe_numeric('"AMOUNT_UNCOVERED"') }} as source_amount_uncovered,
        "AMOUNT_UNCOVERED" as source_amount_uncovered_raw,
        {{ safe_numeric('"REVENUE"') }} as source_revenue,
        "REVENUE" as source_revenue_raw,
        {{ safe_integer('"COVERED_ENCOUNTERS"') }} as covered_encounters,
        {{ safe_integer('"UNCOVERED_ENCOUNTERS"') }} as uncovered_encounters,
        {{ safe_integer('"COVERED_MEDICATIONS"') }} as covered_medications,
        {{ safe_integer('"UNCOVERED_MEDICATIONS"') }} as uncovered_medications,
        {{ safe_integer('"COVERED_PROCEDURES"') }} as covered_procedures,
        {{ safe_integer('"UNCOVERED_PROCEDURES"') }} as uncovered_procedures,
        {{ safe_integer('"COVERED_IMMUNIZATIONS"') }} as covered_immunizations,
        {{ safe_integer('"UNCOVERED_IMMUNIZATIONS"') }} as uncovered_immunizations,
        {{ safe_integer('"UNIQUE_CUSTOMERS"') }} as unique_customers,
        {{ safe_numeric('"QOLS_AVG"') }} as quality_of_life_score_average,
        {{ safe_integer('"MEMBER_MONTHS"') }} as member_months,
        _source_filename as source_filename,
        _source_row_number as source_row_number,
        _load_id as load_id,
        _loaded_at_utc as loaded_at_utc,
        count(*) over (partition by {{ required_dedupe_key('"Id"') }}) as source_duplicate_count,
        row_number() over (
            partition by {{ required_dedupe_key('"Id"') }}
            order by _loaded_at_utc desc, _source_row_number desc
        ) as duplicate_rank
    from {{ source('raw_synthea', 'payers') }}
)

select *
from typed
where duplicate_rank = 1
