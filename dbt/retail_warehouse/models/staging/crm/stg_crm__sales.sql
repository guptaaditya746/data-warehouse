{{ config(
    materialized='incremental',
    unique_key='sales_line_id',
    incremental_strategy='delete+insert',
    on_schema_change='fail'
) }}

with source_data as (
    select
        md5(concat_ws('|', order_number, product_key, customer_id::text, coalesce(order_date::text, ''))) as sales_line_id,
        trim(order_number) as order_number,
        trim(product_key) as product_number,
        customer_id,
        order_date,
        shipping_date,
        due_date,
        case
            when sales_amount is null or sales_amount <= 0
              or sales_amount <> quantity * abs(unit_price)
            then quantity * abs(unit_price)
            else sales_amount
        end::numeric(18,2) as sales_amount,
        quantity,
        case
            when unit_price is null or unit_price <= 0
            then sales_amount / nullif(quantity, 0)
            else unit_price
        end::numeric(18,2) as unit_price,
        _ingested_at,
        _batch_id
    from {{ source('raw_crm', 'crm_sales') }}
    {% if is_incremental() %}
      where _ingested_at > (select coalesce(max(_ingested_at), '1900-01-01'::timestamptz) from {{ this }})
    {% endif %}
)
select * from source_data
