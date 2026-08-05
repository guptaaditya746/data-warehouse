select
    product_id,
    replace(substring(product_key from 1 for 5), '-', '_') as category_id,
    substring(product_key from 7) as product_number,
    trim(product_name) as product_name,
    coalesce(product_cost, 0)::numeric(18,2) as product_cost,
    case upper(trim(product_line))
        when 'M' then 'Mountain'
        when 'R' then 'Road'
        when 'S' then 'Other Sales'
        when 'T' then 'Touring'
        else 'Unknown'
    end as product_line,
    start_date,
    coalesce(
        end_date,
        (lead(start_date) over (partition by product_key order by start_date) - interval '1 day')::date
    ) as end_date,
    _ingested_at,
    _batch_id
from {{ source('raw_crm', 'crm_products') }}
