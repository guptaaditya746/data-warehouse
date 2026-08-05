select
    trim(category_id) as category_id,
    trim(category) as category,
    trim(subcategory) as subcategory,
    trim(maintenance) as maintenance,
    _ingested_at,
    _batch_id
from {{ source('raw_erp', 'erp_categories') }}
