select
    product.product_id,
    product.product_number,
    product.product_name,
    product.category_id,
    coalesce(category.category, 'Unknown') as category,
    coalesce(category.subcategory, 'Unknown') as subcategory,
    coalesce(category.maintenance, 'Unknown') as maintenance,
    product.product_cost,
    product.product_line,
    product.start_date,
    product.end_date,
    greatest(product._ingested_at, coalesce(category._ingested_at, product._ingested_at)) as _loaded_at
from {{ ref('stg_crm__products') }} product
left join {{ ref('stg_erp__categories') }} category using (category_id)
