with all_org as (
    select org_group_code, org_group_name, department_code, department_name,
           program_code, program_name, fiscal_year
    from {{ ref('stg_budget') }}
    union all
    select org_group_code, org_group_name, department_code, department_name,
           program_code, program_name, fiscal_year
    from {{ ref('stg_actuals') }}
),

org_group_names as (
    select org_group_code, org_group_name
    from all_org
    qualify row_number() over (
        partition by org_group_code
        order by fiscal_year desc, org_group_name
    ) = 1
),

department_names as (
    select department_code, department_name
    from all_org
    qualify row_number() over (
        partition by department_code
        order by fiscal_year desc, department_name
    ) = 1
),

program_names as (
    select department_code, program_code, program_name
    from all_org
    qualify row_number() over (
        partition by department_code, program_code
        order by fiscal_year desc, program_name
    ) = 1
),

combos as (
    select distinct org_group_code, department_code, program_code
    from all_org
)

select
    {{ dbt_utils.generate_surrogate_key(['c.org_group_code', 'c.department_code', 'c.program_code']) }}
        as organization_key,
    c.org_group_code,
    og.org_group_name,
    c.department_code,
    d.department_name,
    c.program_code,
    p.program_name
from combos c
left join org_group_names og on c.org_group_code = og.org_group_code
left join department_names d on c.department_code = d.department_code
left join program_names p
    on c.department_code = p.department_code
   and c.program_code = p.program_code