select
    metric_name,
    metric_value,
    numerator,
    denominator
from analytics.reconciliation_summary
order by metric_name;

select
    metric_name,
    metric_value
from analytics.data_quality_summary
order by metric_name;

select 'potentially_unbilled_encounters' as metric_name, count(*) as metric_value
from analytics.fct_unbilled_encounters
union all
select 'duplicate_claim_identifiers', count(*)
from analytics.fct_duplicate_claims
union all
select 'code_validation_exceptions', count(*)
from analytics.fct_code_mismatches
union all
select 'incomplete_record_exceptions', count(*)
from analytics.fct_incomplete_records
order by metric_name;
