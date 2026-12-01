with typed as (
    select
        {{ clean_text('"Id"') }} as encounter_id,
        {{ safe_timestamptz('"START"') }} as encounter_start_at,
        "START" as encounter_start_at_raw,
        {{ safe_timestamptz('"STOP"') }} as encounter_stop_at,
        "STOP" as encounter_stop_at_raw,
        {{ clean_text('"PATIENT"') }} as patient_id,
        {{ clean_text('"ORGANIZATION"') }} as organization_id,
        {{ clean_text('"PROVIDER"') }} as provider_id,
        {{ clean_text('"PAYER"') }} as payer_id,
        {{ normalize_code('"ENCOUNTERCLASS"') }} as encounter_class,
        {{ normalize_code('"CODE"') }} as encounter_code,
        "CODE" as encounter_code_raw,
        {{ clean_text('"DESCRIPTION"') }} as encounter_description,
        {{ safe_numeric('"BASE_ENCOUNTER_COST"') }} as base_encounter_cost,
        "BASE_ENCOUNTER_COST" as base_encounter_cost_raw,
        {{ safe_numeric('"TOTAL_CLAIM_COST"') }} as total_claim_cost,
        "TOTAL_CLAIM_COST" as total_claim_cost_raw,
        {{ safe_numeric('"PAYER_COVERAGE"') }} as payer_coverage,
        "PAYER_COVERAGE" as payer_coverage_raw,
        {{ normalize_code('"REASONCODE"') }} as reason_code,
        "REASONCODE" as reason_code_raw,
        {{ clean_text('"REASONDESCRIPTION"') }} as reason_description,
        _source_filename as source_filename,
        _source_row_number as source_row_number,
        _load_id as load_id,
        _loaded_at_utc as loaded_at_utc,
        count(*) over (partition by {{ required_dedupe_key('"Id"') }}) as source_duplicate_count,
        row_number() over (
            partition by {{ required_dedupe_key('"Id"') }}
            order by _loaded_at_utc desc, _source_row_number desc
        ) as duplicate_rank
    from {{ source('raw_synthea', 'encounters') }}
)

select *
from typed
where duplicate_rank = 1
