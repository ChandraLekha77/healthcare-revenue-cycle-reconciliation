select
    entity_type,
    entity_id,
    count(*) as leakage_row_count
from {{ ref('fct_revenue_leakage') }}
group by entity_type, entity_id
having count(*) > 1
