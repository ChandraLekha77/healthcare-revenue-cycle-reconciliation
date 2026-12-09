{{ config(materialized='table') }}

with dated_claims as (
    select
        accounts_receivable.*,
        max(
            greatest(
                service_at::date,
                last_transaction_at::date
            )
        ) over () as reporting_as_of_date
    from {{ ref('fct_accounts_receivable') }} as accounts_receivable
),

aged_claims as (
    select
        *,
        greatest(calculated_outstanding_balance, 0::numeric)
            as positive_outstanding_balance,
        calculated_outstanding_balance > 0.01 as is_open_ar,
        case
            when calculated_outstanding_balance > 0.01
                then calculated_outstanding_balance
            else 0::numeric
        end as eligible_outstanding_balance,
        case
            when calculated_outstanding_balance > 0.01
             and service_at is not null
                then reporting_as_of_date - service_at::date
        end as days_in_ar
    from dated_claims
)

select
    *,
    case
        when not is_open_ar then 'not_open_ar'
        when days_in_ar is null then 'unknown_age'
        when days_in_ar <= 30 then '0_30'
        when days_in_ar <= 60 then '31_60'
        when days_in_ar <= 90 then '61_90'
        else '90_plus'
    end as ar_aging_bucket
from aged_claims
