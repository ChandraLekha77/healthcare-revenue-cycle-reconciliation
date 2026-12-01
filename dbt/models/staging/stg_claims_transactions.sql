with typed as (
    select
        {{ clean_text('"ID"') }} as transaction_id,
        {{ clean_text('"CLAIMID"') }} as claim_id,
        {{ clean_text('"CHARGEID"') }} as charge_id,
        {{ clean_text('"PATIENTID"') }} as patient_id,
        {{ normalize_code('"TYPE"') }} as transaction_type,
        {{ safe_numeric('"AMOUNT"') }} as amount,
        "AMOUNT" as amount_raw,
        {{ normalize_code('"METHOD"') }} as method,
        {{ safe_timestamptz('"FROMDATE"') }} as from_at,
        "FROMDATE" as from_at_raw,
        {{ safe_timestamptz('"TODATE"') }} as to_at,
        "TODATE" as to_at_raw,
        {{ clean_text('"PLACEOFSERVICE"') }} as place_of_service,
        {{ normalize_code('"PROCEDURECODE"') }} as procedure_code,
        "PROCEDURECODE" as procedure_code_raw,
        {{ normalize_code('"MODIFIER1"') }} as modifier_1,
        "MODIFIER1" as modifier_1_raw,
        {{ normalize_code('"MODIFIER2"') }} as modifier_2,
        "MODIFIER2" as modifier_2_raw,
        {{ clean_text('"DIAGNOSISREF1"') }} as diagnosis_reference_1,
        {{ clean_text('"DIAGNOSISREF2"') }} as diagnosis_reference_2,
        {{ clean_text('"DIAGNOSISREF3"') }} as diagnosis_reference_3,
        {{ clean_text('"DIAGNOSISREF4"') }} as diagnosis_reference_4,
        {{ safe_numeric('"UNITS"') }} as units,
        "UNITS" as units_raw,
        {{ clean_text('"DEPARTMENTID"') }} as department_id,
        {{ clean_text('"NOTES"') }} as notes,
        {{ safe_numeric('"UNITAMOUNT"') }} as unit_amount,
        "UNITAMOUNT" as unit_amount_raw,
        {{ clean_text('"TRANSFEROUTID"') }} as transfer_out_id,
        {{ normalize_code('"TRANSFERTYPE"') }} as transfer_type,
        {{ safe_numeric('"PAYMENTS"') }} as payments_component,
        "PAYMENTS" as payments_component_raw,
        {{ safe_numeric('"ADJUSTMENTS"') }} as adjustments_component,
        "ADJUSTMENTS" as adjustments_component_raw,
        {{ safe_numeric('"TRANSFERS"') }} as transfers_component,
        "TRANSFERS" as transfers_component_raw,
        {{ safe_numeric('"OUTSTANDING"') }} as outstanding_component,
        "OUTSTANDING" as outstanding_component_raw,
        {{ clean_text('"APPOINTMENTID"') }} as appointment_id,
        {{ clean_text('"LINENOTE"') }} as line_note,
        {{ clean_text('"PATIENTINSURANCEID"') }} as patient_insurance_id,
        {{ clean_text('"FEESCHEDULEID"') }} as fee_schedule_id,
        {{ clean_text('"PROVIDERID"') }} as provider_id,
        {{ clean_text('"SUPERVISINGPROVIDERID"') }} as supervising_provider_id,
        _source_filename as source_filename,
        _source_row_number as source_row_number,
        _load_id as load_id,
        _loaded_at_utc as loaded_at_utc,
        count(*) over (partition by {{ required_dedupe_key('"ID"') }}) as source_duplicate_count,
        row_number() over (
            partition by {{ required_dedupe_key('"ID"') }}
            order by _loaded_at_utc desc, _source_row_number desc
        ) as duplicate_rank
    from {{ source('raw_synthea', 'claims_transactions') }}
)

select *
from typed
where duplicate_rank = 1
