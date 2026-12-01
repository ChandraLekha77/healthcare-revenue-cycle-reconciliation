with typed as (
    select
        {{ safe_timestamptz('"START"') }} as procedure_start_at,
        "START" as procedure_start_at_raw,
        {{ safe_timestamptz('"STOP"') }} as procedure_stop_at,
        "STOP" as procedure_stop_at_raw,
        {{ clean_text('"PATIENT"') }} as patient_id,
        {{ clean_text('"ENCOUNTER"') }} as encounter_id,
        {{ normalize_code('"CODE"') }} as procedure_code,
        "CODE" as procedure_code_raw,
        {{ clean_text('"DESCRIPTION"') }} as procedure_description,
        {{ safe_numeric('"BASE_COST"') }} as base_cost,
        "BASE_COST" as base_cost_raw,
        {{ normalize_code('"REASONCODE"') }} as reason_code,
        "REASONCODE" as reason_code_raw,
        {{ clean_text('"REASONDESCRIPTION"') }} as reason_description,
        _source_filename as source_filename,
        _source_row_number as source_row_number,
        _load_id as load_id,
        _loaded_at_utc as loaded_at_utc,
        count(*) over (
            partition by "START", "STOP", "PATIENT", "ENCOUNTER", "CODE",
                "DESCRIPTION", "BASE_COST", "REASONCODE", "REASONDESCRIPTION"
        ) as source_duplicate_count,
        row_number() over (
            partition by "START", "STOP", "PATIENT", "ENCOUNTER", "CODE",
                "DESCRIPTION", "BASE_COST", "REASONCODE", "REASONDESCRIPTION"
            order by _loaded_at_utc desc, _source_row_number desc
        ) as duplicate_rank
    from {{ source('raw_synthea', 'procedures') }}
)

select *
from typed
where duplicate_rank = 1
