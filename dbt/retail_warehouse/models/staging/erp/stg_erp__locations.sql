select
    replace(customer_number, '-', '') as customer_number,
    case
        when trim(country) = 'DE' then 'Germany'
        when trim(country) in ('US', 'USA') then 'United States'
        when trim(country) = '' or country is null then 'Unknown'
        else trim(country)
    end as country,
    _ingested_at,
    _batch_id
from {{ source('raw_erp', 'erp_locations') }}
