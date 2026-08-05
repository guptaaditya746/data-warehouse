with ranked as (
    select
        customer_id,
        trim(customer_number) as customer_number,
        nullif(trim(first_name), '') as first_name,
        nullif(trim(last_name), '') as last_name,
        case upper(trim(marital_status))
            when 'S' then 'Single'
            when 'M' then 'Married'
            when 'SINGLE' then 'Single'
            when 'MARRIED' then 'Married'
            else 'Unknown'
        end as marital_status,
        case upper(trim(gender))
            when 'F' then 'Female'
            when 'FEMALE' then 'Female'
            when 'M' then 'Male'
            when 'MALE' then 'Male'
            else 'Unknown'
        end as gender,
        created_date,
        _ingested_at,
        _batch_id,
        row_number() over (partition by customer_id order by created_date desc nulls last, _ingested_at desc) as row_rank
    from {{ source('raw_crm', 'crm_customers') }}
    where customer_id is not null
)
select
    customer_id, customer_number, first_name, last_name, marital_status, gender,
    created_date, _ingested_at, _batch_id
from ranked
where row_rank = 1
