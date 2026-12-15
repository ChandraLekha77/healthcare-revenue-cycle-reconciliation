-- Unfiltered A/R card and source reconciliation.
select
    sum(eligible_outstanding_balance) as dashboard_eligible_outstanding_balance,
    count(*) filter (
        where is_open_ar and days_in_ar is not null
    ) as dashboard_open_aged_claim_count,
    max(reporting_as_of_date) as reporting_as_of_date
from analytics.mart_ar_aging_detail;

select
    sum(eligible_outstanding_balance) as source_eligible_outstanding_balance,
    count(*) filter (
        where is_open_ar and days_in_ar is not null
    ) as source_open_aged_claim_count
from analytics.fct_ar_aging;

-- Four aging buckets used by the Power BI column chart.
select
    ar_aging_bucket,
    aging_bucket_sort_order,
    count(*) as claim_count,
    sum(eligible_outstanding_balance) as outstanding_balance
from analytics.mart_ar_aging_detail
where is_open_ar
  and days_in_ar is not null
group by ar_aging_bucket, aging_bucket_sort_order
order by aging_bucket_sort_order;

-- Payer and bucket matrix used for filtered validation.
select
    payer_basis_id,
    payer_name,
    ar_aging_bucket,
    aging_bucket_sort_order,
    count(*) as claim_count,
    sum(eligible_outstanding_balance) as outstanding_balance
from analytics.mart_ar_aging_detail
where is_open_ar
  and days_in_ar is not null
group by
    payer_basis_id,
    payer_name,
    ar_aging_bucket,
    aging_bucket_sort_order
order by payer_name, payer_basis_id, aging_bucket_sort_order;

-- Department-level synthetic revenue analysis.
select
    department_id,
    count(*) as claim_count,
    sum(gross_charge_amount) as gross_charge_amount,
    sum(payment_amount) as payment_amount,
    sum(eligible_outstanding_balance) as eligible_outstanding_balance
from analytics.mart_ar_aging_detail
where department_analysis_eligible
group by department_id
order by gross_charge_amount desc, department_id;

-- Provider-level synthetic revenue analysis.
select
    provider_id,
    count(*) as claim_count,
    sum(gross_charge_amount) as gross_charge_amount,
    sum(payment_amount) as payment_amount,
    sum(eligible_outstanding_balance) as eligible_outstanding_balance
from analytics.mart_ar_aging_detail
where provider_analysis_eligible
group by provider_id
order by gross_charge_amount desc, provider_id;
