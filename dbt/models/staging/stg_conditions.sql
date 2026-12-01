with typed as (
    select
        {{ safe_timestamptz('"START"') }} as condition_start_at,
        "START" as condition_start_at_raw,
        {{ safe_timestamptz('"STOP"') }} as condition_stop_at,
        "STOP" as condition_stop_at_raw,
        {{ clean_text('"PATIENT"') }} as patient_id,
        {{ clean_text('"ENCOUNTER"') }} as encounter_id,
        {{ normalize_code('"CODE"') }} as condition_code,
        "CODE" as condition_code_raw,
        {{ clean_text('"DESCRIPTION"') }} as condition_description,
        _source_filename as source_filename,
        _source_row_number as source_row_number,
        _load_id as load_id,
        _loaded_at_utc as loaded_at_utc,
        count(*) over (
            partition by "START", "STOP", "PATIENT", "ENCOUNTER", "CODE",
                "DESCRIPTION"
        ) as source_duplicate_count,
        row_number() over (
            partition by "START", "STOP", "PATIENT", "ENCOUNTER", "CODE",
                "DESCRIPTION"
            order by _loaded_at_utc desc, _source_row_number desc
        ) as duplicate_rank
    from {{ source('raw_synthea', 'conditions') }}
)

select *
from typed
where duplicate_rank = 1
