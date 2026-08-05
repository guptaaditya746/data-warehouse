# Source Data Contracts

The ingestion code recognizes six source/entity pairs. Paths must begin with the source and entity names below and end in `.csv`.

| Source | Entity | Required columns |
|---|---|---|
| CRM | customers | customer_id, customer_number, first_name, last_name, marital_status, gender, created_date |
| CRM | products | product_id, product_key, product_name, product_cost, product_line, start_date, end_date |
| CRM | sales | order_number, product_key, customer_id, order_date, shipping_date, due_date, sales_amount, quantity, unit_price |
| ERP | customers | customer_number, birth_date, gender |
| ERP | locations | customer_number, country |
| ERP | categories | category_id, category, subcategory, maintenance |

Dates use ISO `YYYY-MM-DD`. Numeric parsing errors reject only the affected row. Missing required headers fail and quarantine the complete file.
