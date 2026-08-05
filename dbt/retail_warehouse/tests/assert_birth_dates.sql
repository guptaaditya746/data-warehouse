select *
from {{ ref('dim_customers') }}
where birth_date > current_date
