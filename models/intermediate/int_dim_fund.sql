with all_funds as (
    select fund_type_code, fund_type_name, fund_code, fund_name,
           fund_category_code, fund_category_name, fiscal_year
    from {{ ref('stg_budget') }}
    union all
    select fund_type_code, fund_type_name, fund_code, fund_name,
           fund_category_code, fund_category_name, fiscal_year
    from {{ ref('stg_actuals') }}
),

fund_type_names as (
    select fund_type_code, fund_type_name
    from all_funds
    qualify row_number() over (
        partition by fund_type_code
        order by fiscal_year desc, fund_type_name
    ) = 1
),

fund_names as (
    select fund_code, fund_name
    from all_funds
    qualify row_number() over (
        partition by fund_code
        order by fiscal_year desc, fund_name
    ) = 1
),

fund_category_names as (
    select fund_category_code, fund_category_name
    from all_funds
    qualify row_number() over (
        partition by fund_category_code
        order by fiscal_year desc, fund_category_name
    ) = 1
),

combos as (
    select distinct fund_type_code, fund_code, fund_category_code
    from all_funds
)

select
    {{ dbt_utils.generate_surrogate_key(['c.fund_type_code', 'c.fund_code', 'c.fund_category_code']) }}
        as fund_key,
    c.fund_type_code,
    ft.fund_type_name,
    c.fund_code,
    f.fund_name,
    c.fund_category_code,
    fc.fund_category_name
from combos c
left join fund_type_names ft on c.fund_type_code = ft.fund_type_code
left join fund_names f on c.fund_code = f.fund_code
left join fund_category_names fc on c.fund_category_code = fc.fund_category_code