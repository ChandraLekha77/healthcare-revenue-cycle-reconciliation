{{ config(materialized='table') }}

with financial_totals as (
    select
        sum(gross_charge_amount)::numeric as gross_charge_amount,
        sum(payment_amount)::numeric as observed_net_collections,
        sum(unclassified_adjustment_amount)::numeric
            as unclassified_adjustment_amount,
        bool_or(has_unclassified_adjustment_activity)
            as has_unclassified_adjustment_activity,
        bool_or(has_unclassified_transaction_type)
            as has_unclassified_transaction_type
    from {{ ref('fct_accounts_receivable') }}
),

ar_totals as (
    select
        max(reporting_as_of_date) as reporting_as_of_date,
        sum(
            positive_outstanding_balance * days_in_ar
        ) filter (where days_in_ar is not null)::numeric as balance_days,
        sum(
            positive_outstanding_balance
        ) filter (where days_in_ar is not null)::numeric
            as aged_positive_outstanding_balance
    from {{ ref('fct_ar_aging') }}
),

kpis as (
    select
        'gross_charges'::text as metric_name,
        financial_totals.gross_charge_amount as metric_value,
        financial_totals.gross_charge_amount as numerator,
        null::numeric as denominator,
        'currency'::text as metric_unit,
        'available'::text as availability_status,
        ar_totals.reporting_as_of_date,
        'sum of source AMOUNT on transactions classified CHARGE'::text
            as metric_definition
    from financial_totals cross join ar_totals

    union all

    select
        'observed_net_collections',
        financial_totals.observed_net_collections,
        financial_totals.observed_net_collections,
        null::numeric,
        'currency',
        case
            when financial_totals.has_unclassified_transaction_type
                then 'partial_unclassified_transaction_types'
            else 'available_observed_payments_only'
        end,
        ar_totals.reporting_as_of_date,
        'sum of PAYMENTS components on PAYMENT transactions; no supported refund type is present'
    from financial_totals cross join ar_totals

    union all

    select
        'gross_collection_rate',
        financial_totals.observed_net_collections
            / nullif(financial_totals.gross_charge_amount, 0),
        financial_totals.observed_net_collections,
        financial_totals.gross_charge_amount,
        'ratio',
        case
            when financial_totals.gross_charge_amount = 0
                then 'unavailable_zero_denominator'
            else 'available_noncontractual'
        end,
        ar_totals.reporting_as_of_date,
        'observed net collections divided by gross charges; this is not net collection rate'
    from financial_totals cross join ar_totals

    union all

    select
        'net_collection_rate',
        null::numeric,
        financial_totals.observed_net_collections,
        null::numeric,
        'ratio',
        'unavailable_missing_contractual_adjustments',
        ar_totals.reporting_as_of_date,
        'numerator is observed net collections; denominator requires gross charges less contractual adjustments'
    from financial_totals cross join ar_totals

    union all

    select
        'days_in_accounts_receivable',
        ar_totals.balance_days
            / nullif(ar_totals.aged_positive_outstanding_balance, 0),
        ar_totals.balance_days,
        ar_totals.aged_positive_outstanding_balance,
        'days',
        case
            when coalesce(ar_totals.aged_positive_outstanding_balance, 0) = 0
                then 'unavailable_no_positive_aged_ar'
            else 'available_weighted_average_age'
        end,
        ar_totals.reporting_as_of_date,
        'positive balance-weighted days from service date to the maximum supported data date'
    from ar_totals

    union all

    select
        'denial_rate', null::numeric, null::numeric, null::numeric, 'ratio',
        'unavailable_missing_denial_status_and_amount',
        ar_totals.reporting_as_of_date,
        'requires a supported denial indicator and denied amount or adjudicated-claim denominator'
    from ar_totals

    union all

    select
        'write_off_rate', null::numeric, null::numeric, null::numeric, 'ratio',
        'unavailable_missing_write_off_classification',
        ar_totals.reporting_as_of_date,
        'requires a supported write-off amount and approved denominator'
    from ar_totals
)

select * from kpis
