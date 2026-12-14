-- Portfolio totals: compare with unfiltered Power BI cards.
select
    sum(payment_amount) as total_payments,
    sum(outstanding_balance) as total_eligible_outstanding_balance,
    sum(open_ar_claim_count) as open_ar_claim_count,
    sum(payer_mix_rate) as payer_mix_rate_total
from analytics.mart_payer_performance;

-- Independent source totals for reconciliation.
select
    (select sum(payment_amount) from analytics.mart_payer_mix)
        as source_payment_total,
    (select sum(outstanding_balance) from analytics.mart_ar_aging_by_payer)
        as source_outstanding_balance_total;

-- Payer-level values: compare each Power BI table/bar row after refresh.
select
    payer_basis_id,
    payer_name,
    payment_amount,
    payer_mix_rate,
    outstanding_balance,
    open_ar_claim_count,
    average_payment_days,
    payment_speed_eligible_claim_count,
    payment_speed_status,
    potential_variance_count,
    potential_payment_variance_amount,
    potential_variance_status,
    denial_count,
    denied_amount,
    denial_status,
    reporting_as_of_date
from analytics.mart_payer_performance
order by payment_amount desc, payer_name, payer_basis_id;

-- Availability controls: unavailable measures must remain null.
select *
from analytics.mart_payer_performance
where (denial_status = 'unavailable_missing_denial_status_and_amount'
       and (denial_count is not null or denied_amount is not null))
   or (potential_variance_status
           = 'unavailable_no_comparable_fee_schedule_records'
       and (potential_variance_count is not null
            or potential_payment_variance_amount is not null));
