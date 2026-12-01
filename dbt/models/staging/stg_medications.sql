with typed as (
    select
        {{ safe_timestamptz('"START"') }} as medication_start_at,
        "START" as medication_start_at_raw,
        {{ safe_timestamptz('"STOP"') }} as medication_stop_at,
        "STOP" as medication_stop_at_raw,
        {{ clean_text('"PATIENT"') }} as patient_id,
        {{ clean_text('"PAYER"') }} as payer_id,
        {{ clean_text('"ENCOUNTER"') }} as encounter_id,
        {{ normalize_code('"CODE"') }} as medication_code,
        "CODE" as medication_code_raw,
        {{ clean_text('"DESCRIPTION"') }} as medication_description,
        {{ safe_numeric('"BASE_COST"') }} as base_cost,
        "BASE_COST" as base_cost_raw,
        {{ safe_numeric('"PAYER_COVERAGE"') }} as payer_coverage,
        "PAYER_COVERAGE" as payer_coverage_raw,
        {{ safe_integer('"DISPENSES"') }} as dispenses,
        "DISPENSES" as dispenses_raw,
        {{ safe_numeric('"TOTALCOST"') }} as total_cost,
        "TOTALCOST" as total_cost_raw,
        {{ normalize_code('"REASONCODE"') }} as reason_code,
        "REASONCODE" as reason_code_raw,
        {{ clean_text('"REASONDESCRIPTION"') }} as reason_description,
        _source_filename as source_filename,
        _source_row_number as source_row_number,
        _load_id as load_id,
        _loaded_at_utc as loaded_at_utc,
        count(*) over (
            partition by "START", "STOP", "PATIENT", "PAYER", "ENCOUNTER",
                "CODE", "DESCRIPTION", "BASE_COST", "PAYER_COVERAGE",
                "DISPENSES", "TOTALCOST", "REASONCODE", "REASONDESCRIPTION"
        ) as source_duplicate_count,
        row_number() over (
            partition by "START", "STOP", "PATIENT", "PAYER", "ENCOUNTER",
                "CODE", "DESCRIPTION", "BASE_COST", "PAYER_COVERAGE",
                "DISPENSES", "TOTALCOST", "REASONCODE", "REASONDESCRIPTION"
            order by _loaded_at_utc desc, _source_row_number desc
        ) as duplicate_rank
    from {{ source('raw_synthea', 'medications') }}
)

select *
from typed
where duplicate_rank = 1
