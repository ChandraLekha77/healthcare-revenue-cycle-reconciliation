select
    procedure_code,
    case
        when count(distinct procedure_description) = 1
            then min(procedure_description)
        else null
    end as procedure_description,
    count(distinct procedure_description) as description_variant_count,
    count(*) as source_occurrence_count,
    min(procedure_start_at) as first_observed_at,
    max(procedure_start_at) as last_observed_at,
    max(loaded_at_utc) as latest_loaded_at_utc
from {{ ref('stg_procedures') }}
group by procedure_code
