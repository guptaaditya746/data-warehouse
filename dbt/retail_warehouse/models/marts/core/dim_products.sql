select
    ('x' || substr(md5(product_id::text), 1, 16))::bit(64)::bigint as product_key,
    product_id,
    product_number,
    product_name,
    category_id,
    category,
    subcategory,
    maintenance,
    product_cost::numeric(18,2) as product_cost,
    product_line,
    start_date,
    end_date,
    _loaded_at
from {{ ref('int_products_enriched') }}
where end_date is null or end_date >= current_date
