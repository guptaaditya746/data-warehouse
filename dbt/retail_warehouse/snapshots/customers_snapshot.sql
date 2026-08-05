{% snapshot customers_snapshot %}
{{
  config(
    target_schema='snapshots',
    unique_key='customer_id',
    strategy='check',
    check_cols=['country', 'marital_status', 'gender']
  )
}}
select * from {{ ref('int_customers_enriched') }}
{% endsnapshot %}
