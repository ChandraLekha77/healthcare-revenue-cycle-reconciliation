select
    metric_name,
    metric_value,
    numerator,
    denominator,
    metric_unit,
    availability_status,
    reporting_as_of_date
from analytics.mart_financial_kpis
where metric_name in (
    'gross_charges',
    'observed_net_collections',
    'net_collection_rate',
    'days_in_accounts_receivable'
)
order by metric_name;

select
    sum(gross_charge_amount) as trend_gross_charges,
    sum(observed_net_collections) as trend_observed_net_collections
from analytics.mart_executive_financial_trends;

select
    sum(charge_amount) as source_gross_charges,
    sum(payment_amount) as source_observed_net_collections
from analytics.fct_financial_transactions;

select
    reporting_month,
    latest_reporting_month,
    is_latest_36_months,
    payer_name,
    gross_charge_amount,
    observed_net_collections,
    gross_collection_rate,
    net_collection_rate,
    net_collection_rate_status
from analytics.mart_executive_financial_trends
order by reporting_month, payer_name;
