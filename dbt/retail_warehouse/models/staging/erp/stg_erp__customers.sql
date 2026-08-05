select
    case when customer_number like 'NAS%' then substring(customer_number from 4) else customer_number end as customer_number,
    case when birth_date > current_date then null else birth_date end as birth_date,
    case upper(trim(gender))
        when 'F' then 'Female'
        when 'FEMALE' then 'Female'
        when 'M' then 'Male'
        when 'MALE' then 'Male'
        else 'Unknown'
    end as gender,
    _ingested_at,
    _batch_id
from {{ source('raw_erp', 'erp_customers') }}
