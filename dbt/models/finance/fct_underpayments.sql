{{ config(materialized='table') }}

with charge_lines as (
    select
        transaction_id,
        claim_id,
        charge_id,
        patient_id,
        procedure_code,
        modifier_1,
        modifier_2,
        case
            when modifier_1 is null and modifier_2 is null then ''
            when modifier_1 is not null and modifier_2 is null then modifier_1
            when modifier_1 is null and modifier_2 is not null then modifier_2
        end as comparison_modifier,
        case
            when upper(place_of_service) = 'FACILITY' then 'facility'
            when upper(place_of_service) = 'NONFACILITY' then 'nonfacility'
        end as service_setting,
        place_of_service,
        from_at as service_at,
        units,
        amount as charge_amount
    from {{ ref('fct_claims_transactions') }}
    where transaction_type = 'CHARGE'
),

payment_by_charge as (
    select
        claim_id,
        charge_id,
        sum(payments_component)::numeric as linked_payment_amount,
        count(*) as linked_payment_transaction_count
    from {{ ref('fct_claims_transactions') }}
    where transaction_type = 'PAYMENT'
      and charge_id is not null
    group by claim_id, charge_id
),

reference_candidates as (
    select
        charge_lines.*,
        reference.fee_schedule_reference_id,
        reference.status_code as reference_status_code,
        reference.total_nonfacility_rvu,
        reference.total_facility_rvu,
        reference.conversion_factor,
        reference.national_nonfacility_reference_amount,
        reference.national_facility_reference_amount,
        reference.reference_version,
        reference.reference_effective_start,
        reference.reference_effective_end,
        row_number() over (
            partition by charge_lines.transaction_id
            order by
                reference.reference_effective_start desc nulls last,
                reference.source_row_number
        ) as reference_rank
    from charge_lines
    left join {{ ref('int_mpfs_fee_schedule') }} as reference
        on upper(charge_lines.procedure_code) = reference.procedure_code
       and charge_lines.comparison_modifier = reference.modifier
),

selected_reference as (
    select *
    from reference_candidates
    where reference_rank = 1
),

comparison_inputs as (
    select
        selected_reference.*,
        payment_by_charge.linked_payment_amount,
        coalesce(payment_by_charge.linked_payment_transaction_count, 0)
            as linked_payment_transaction_count,
        case
            when service_setting = 'facility'
                then national_facility_reference_amount * units
            when service_setting = 'nonfacility'
                then national_nonfacility_reference_amount * units
        end as candidate_national_reference_amount
    from selected_reference
    left join payment_by_charge using (claim_id, charge_id)
)

select
    concat('mpfs_comparison:', transaction_id) as comparison_id,
    transaction_id,
    claim_id,
    charge_id,
    patient_id,
    procedure_code,
    modifier_1,
    modifier_2,
    comparison_modifier,
    service_setting,
    place_of_service,
    service_at,
    units,
    charge_amount,
    fee_schedule_reference_id,
    reference_status_code,
    total_nonfacility_rvu,
    total_facility_rvu,
    conversion_factor,
    national_nonfacility_reference_amount,
    national_facility_reference_amount,
    candidate_national_reference_amount,
    reference_version,
    reference_effective_start,
    reference_effective_end,
    linked_payment_transaction_count,
    linked_payment_amount,
    false as locality_adjustment_available,
    case
        when procedure_code is null then 'procedure_code_unavailable'
        when comparison_modifier is null then 'multiple_modifier_context_unsupported'
        when fee_schedule_reference_id is null then 'mpfs_code_modifier_unmatched'
        when service_at is null then 'service_date_unavailable'
        when service_at::date not between reference_effective_start
            and reference_effective_end then 'reference_date_not_applicable'
        when reference_status_code <> 'A' then 'reference_status_not_active'
        when units is null or units <= 0 then 'units_not_comparable'
        when service_setting is null then 'service_setting_unavailable'
        when linked_payment_transaction_count = 0
            then 'charge_payment_link_unavailable'
        else 'locality_adjustment_unavailable'
    end as comparison_status,
    null::numeric as expected_reference_amount,
    null::numeric as actual_payment_amount,
    null::numeric as payment_variance_amount,
    false as potential_payment_variance,
    'cms_national_rvu_reference_not_contractual_allowed_amount'
        as interpretation
from comparison_inputs
