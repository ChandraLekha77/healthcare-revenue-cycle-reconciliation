{{ config(materialized='view') }}

select
    concat(_dataset_id, ':', _source_row_number) as fee_schedule_reference_id,
    upper(nullif(btrim(hcpcs_code), '')) as procedure_code,
    upper(coalesce(nullif(btrim(modifier), ''), '')) as modifier,
    nullif(btrim(description), '') as procedure_description,
    upper(nullif(btrim(status_code), '')) as status_code,
    case
        when btrim(total_nonfacility_rvu) ~ '^-?[0-9]+(\.[0-9]+)?$'
            then btrim(total_nonfacility_rvu)::numeric
    end as total_nonfacility_rvu,
    case
        when btrim(total_facility_rvu) ~ '^-?[0-9]+(\.[0-9]+)?$'
            then btrim(total_facility_rvu)::numeric
    end as total_facility_rvu,
    case
        when btrim(conversion_factor) ~ '^-?[0-9]+(\.[0-9]+)?$'
            then btrim(conversion_factor)::numeric
    end as conversion_factor,
    case
        when btrim(total_nonfacility_rvu) ~ '^-?[0-9]+(\.[0-9]+)?$'
         and btrim(conversion_factor) ~ '^-?[0-9]+(\.[0-9]+)?$'
            then btrim(total_nonfacility_rvu)::numeric
               * btrim(conversion_factor)::numeric
    end as national_nonfacility_reference_amount,
    case
        when btrim(total_facility_rvu) ~ '^-?[0-9]+(\.[0-9]+)?$'
         and btrim(conversion_factor) ~ '^-?[0-9]+(\.[0-9]+)?$'
            then btrim(total_facility_rvu)::numeric
               * btrim(conversion_factor)::numeric
    end as national_facility_reference_amount,
    _dataset_id as reference_version,
    _effective_start as reference_effective_start,
    _effective_end as reference_effective_end,
    _source_filename as source_filename,
    _source_member as source_member,
    _source_row_number as source_row_number,
    _load_id as load_id,
    _loaded_at_utc as loaded_at_utc
from {{ source('raw_cms', 'cms_mpfs_rvu26d') }}
where nullif(btrim(hcpcs_code), '') is not null
