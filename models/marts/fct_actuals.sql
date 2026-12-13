select
    {{ dbt_utils.generate_surrogate_key(['org_group_code', 'department_code', 'program_code']) }}
        as organization_key,
    {{ dbt_utils.generate_surrogate_key(['character_code', 'object_code', 'sub_object_code']) }}
        as account_key,
    {{ dbt_utils.generate_surrogate_key(['fund_type_code', 'fund_code', 'fund_category_code']) }}
        as fund_key,
    fiscal_year,
    revenue_or_spending,
    related_govt_units,
    actual_amount
from {{ ref('stg_actuals') }}