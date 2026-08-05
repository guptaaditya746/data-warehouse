{{ config(materialized='table') }}

with dates as (
    select generate_series('2010-01-01'::date, '2035-12-31'::date, interval '1 day')::date as full_date
)
select
    to_char(full_date, 'YYYYMMDD')::integer as date_key,
    full_date,
    extract(day from full_date)::smallint as day_of_month,
    extract(isodow from full_date)::smallint as iso_day_of_week,
    trim(to_char(full_date, 'Day')) as day_name,
    extract(week from full_date)::smallint as week_of_year,
    extract(month from full_date)::smallint as month_number,
    trim(to_char(full_date, 'Month')) as month_name,
    extract(quarter from full_date)::smallint as quarter_number,
    extract(year from full_date)::smallint as year_number,
    extract(isodow from full_date) in (6, 7) as is_weekend
from dates
