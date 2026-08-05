select
    crm.customer_id,
    crm.customer_number,
    crm.first_name,
    crm.last_name,
    coalesce(loc.country, 'Unknown') as country,
    crm.marital_status,
    case when crm.gender <> 'Unknown' then crm.gender else coalesce(erp.gender, 'Unknown') end as gender,
    erp.birth_date,
    crm.created_date,
    greatest(crm._ingested_at, coalesce(erp._ingested_at, crm._ingested_at), coalesce(loc._ingested_at, crm._ingested_at)) as _loaded_at
from {{ ref('stg_crm__customers') }} crm
left join {{ ref('stg_erp__customers') }} erp using (customer_number)
left join {{ ref('stg_erp__locations') }} loc using (customer_number)
