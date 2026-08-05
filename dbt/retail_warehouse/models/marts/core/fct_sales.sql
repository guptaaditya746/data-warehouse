{{ config(
    materialized='incremental',
    unique_key='sales_line_id',
    incremental_strategy='delete+insert',
    on_schema_change='fail',
    contract={'enforced': false}
) }}

select
    sales.sales_line_id,
    sales.order_number,
    coalesce(product.product_key, 0::bigint) as product_key,
    coalesce(customer.customer_key, 0::bigint) as customer_key,
    to_char(sales.order_date, 'YYYYMMDD')::integer as order_date_key,
    sales.order_date,
    sales.shipping_date,
    sales.due_date,
    sales.sales_amount,
    sales.quantity,
    sales.unit_price,
    sales.shipping_date - sales.order_date as shipping_lead_days,
    sales._ingested_at as _loaded_at
from {{ ref('stg_crm__sales') }} sales
left join {{ ref('dim_products') }} product using (product_number)
left join {{ ref('dim_customers') }} customer using (customer_id)
{% if is_incremental() %}
where sales._ingested_at > (select coalesce(max(_loaded_at), '1900-01-01'::timestamptz) from {{ this }})
{% endif %}
