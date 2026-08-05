{{ config(contract={'enforced': true}) }}

select
    ('x' || substr(md5(customer_id::text), 1, 16))::bit(64)::bigint as customer_key,
    customer_id,
    customer_number,
    first_name,
    last_name,
    country,
    marital_status,
    gender,
    birth_date,
    created_date,
    _loaded_at
from {{ ref('int_customers_enriched') }}
