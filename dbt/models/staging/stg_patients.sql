with typed as (
    select
        {{ clean_text('"Id"') }} as patient_id,
        {{ safe_date('"BIRTHDATE"') }} as birth_date,
        "BIRTHDATE" as birth_date_raw,
        {{ safe_date('"DEATHDATE"') }} as death_date,
        "DEATHDATE" as death_date_raw,
        {{ clean_text('"SSN"') }} as ssn,
        {{ clean_text('"DRIVERS"') }} as drivers_license,
        {{ clean_text('"PASSPORT"') }} as passport_number,
        {{ clean_text('"PREFIX"') }} as name_prefix,
        {{ clean_text('"FIRST"') }} as first_name,
        {{ clean_text('"LAST"') }} as last_name,
        {{ clean_text('"SUFFIX"') }} as name_suffix,
        {{ clean_text('"MAIDEN"') }} as maiden_name,
        {{ normalize_code('"MARITAL"') }} as marital_status,
        {{ clean_text('"RACE"') }} as race,
        {{ clean_text('"ETHNICITY"') }} as ethnicity,
        {{ normalize_code('"GENDER"') }} as gender,
        {{ clean_text('"BIRTHPLACE"') }} as birthplace,
        {{ clean_text('"ADDRESS"') }} as address,
        {{ clean_text('"CITY"') }} as city,
        {{ normalize_code('"STATE"') }} as state,
        {{ clean_text('"COUNTY"') }} as county,
        {{ clean_text('"ZIP"') }} as postal_code,
        {{ safe_numeric('"LAT"') }} as latitude,
        "LAT" as latitude_raw,
        {{ safe_numeric('"LON"') }} as longitude,
        "LON" as longitude_raw,
        {{ safe_numeric('"HEALTHCARE_EXPENSES"') }} as healthcare_expenses,
        "HEALTHCARE_EXPENSES" as healthcare_expenses_raw,
        {{ safe_numeric('"HEALTHCARE_COVERAGE"') }} as healthcare_coverage,
        "HEALTHCARE_COVERAGE" as healthcare_coverage_raw,
        _source_filename as source_filename,
        _source_row_number as source_row_number,
        _load_id as load_id,
        _loaded_at_utc as loaded_at_utc,
        count(*) over (partition by {{ required_dedupe_key('"Id"') }}) as source_duplicate_count,
        row_number() over (
            partition by {{ required_dedupe_key('"Id"') }}
            order by _loaded_at_utc desc, _source_row_number desc
        ) as duplicate_rank
    from {{ source('raw_synthea', 'patients') }}
)

select *
from typed
where duplicate_rank = 1
