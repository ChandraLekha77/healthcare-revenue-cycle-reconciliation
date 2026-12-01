with typed as (
    select
        {{ clean_text('"Id"') }} as claim_id,
        {{ clean_text('"PATIENTID"') }} as patient_id,
        {{ clean_text('"PROVIDERID"') }} as provider_id,
        {{ clean_text('"PRIMARYPATIENTINSURANCEID"') }} as primary_patient_insurance_id,
        {{ clean_text('"SECONDARYPATIENTINSURANCEID"') }} as secondary_patient_insurance_id,
        {{ clean_text('"DEPARTMENTID"') }} as department_id,
        {{ clean_text('"PATIENTDEPARTMENTID"') }} as patient_department_id,
        {{ normalize_code('"DIAGNOSIS1"') }} as diagnosis_1_code,
        "DIAGNOSIS1" as diagnosis_1_code_raw,
        {{ normalize_code('"DIAGNOSIS2"') }} as diagnosis_2_code,
        "DIAGNOSIS2" as diagnosis_2_code_raw,
        {{ normalize_code('"DIAGNOSIS3"') }} as diagnosis_3_code,
        "DIAGNOSIS3" as diagnosis_3_code_raw,
        {{ normalize_code('"DIAGNOSIS4"') }} as diagnosis_4_code,
        "DIAGNOSIS4" as diagnosis_4_code_raw,
        {{ normalize_code('"DIAGNOSIS5"') }} as diagnosis_5_code,
        "DIAGNOSIS5" as diagnosis_5_code_raw,
        {{ normalize_code('"DIAGNOSIS6"') }} as diagnosis_6_code,
        "DIAGNOSIS6" as diagnosis_6_code_raw,
        {{ normalize_code('"DIAGNOSIS7"') }} as diagnosis_7_code,
        "DIAGNOSIS7" as diagnosis_7_code_raw,
        {{ normalize_code('"DIAGNOSIS8"') }} as diagnosis_8_code,
        "DIAGNOSIS8" as diagnosis_8_code_raw,
        {{ clean_text('"REFERRINGPROVIDERID"') }} as referring_provider_id,
        {{ clean_text('"APPOINTMENTID"') }} as appointment_id,
        {{ safe_timestamptz('"CURRENTILLNESSDATE"') }} as current_illness_at,
        "CURRENTILLNESSDATE" as current_illness_at_raw,
        {{ safe_timestamptz('"SERVICEDATE"') }} as service_at,
        "SERVICEDATE" as service_at_raw,
        {{ clean_text('"SUPERVISINGPROVIDERID"') }} as supervising_provider_id,
        {{ normalize_code('"STATUS1"') }} as status_1,
        {{ normalize_code('"STATUS2"') }} as status_2,
        {{ normalize_code('"STATUSP"') }} as status_patient,
        {{ safe_numeric('"OUTSTANDING1"') }} as outstanding_1,
        "OUTSTANDING1" as outstanding_1_raw,
        {{ safe_numeric('"OUTSTANDING2"') }} as outstanding_2,
        "OUTSTANDING2" as outstanding_2_raw,
        {{ safe_numeric('"OUTSTANDINGP"') }} as outstanding_patient,
        "OUTSTANDINGP" as outstanding_patient_raw,
        {{ safe_timestamptz('"LASTBILLEDDATE1"') }} as last_billed_at_1,
        "LASTBILLEDDATE1" as last_billed_at_1_raw,
        {{ safe_timestamptz('"LASTBILLEDDATE2"') }} as last_billed_at_2,
        "LASTBILLEDDATE2" as last_billed_at_2_raw,
        {{ safe_timestamptz('"LASTBILLEDDATEP"') }} as last_billed_at_patient,
        "LASTBILLEDDATEP" as last_billed_at_patient_raw,
        {{ clean_text('"HEALTHCARECLAIMTYPEID1"') }} as healthcare_claim_type_id_1,
        {{ clean_text('"HEALTHCARECLAIMTYPEID2"') }} as healthcare_claim_type_id_2,
        _source_filename as source_filename,
        _source_row_number as source_row_number,
        _load_id as load_id,
        _loaded_at_utc as loaded_at_utc,
        count(*) over (partition by {{ required_dedupe_key('"Id"') }}) as source_duplicate_count,
        row_number() over (
            partition by {{ required_dedupe_key('"Id"') }}
            order by _loaded_at_utc desc, _source_row_number desc
        ) as duplicate_rank
    from {{ source('raw_synthea', 'claims') }}
)

select *
from typed
where duplicate_rank = 1
