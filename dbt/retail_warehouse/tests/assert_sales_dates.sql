select *
from {{ ref('fct_sales') }}
where order_date > shipping_date
   or order_date > due_date
