with source as (
    select * from {{ source('raw_financial', 'spending_and_revenue') }}
),

cleaned as (
    select
        cast(fiscal_year as integer)                                  as fiscal_year,
        initcap(trim(revenue_or_spending))                            as revenue_or_spending,
        initcap(trim(related_govt_units))                             as related_govt_units,

        trim(organization_group_code)                                 as org_group_code,
        trim(organization_group)                                      as org_group_name,
        trim(department_code)                                         as department_code,
        trim(department)                                              as department_name,
        coalesce(nullif(trim(program_code), ''), 'UNASSIGNED')        as program_code,
        coalesce(nullif(trim(program), ''), 'Unassigned Program')     as program_name,

        trim(character_code)                                          as character_code,
        initcap(trim(character))                                      as character_name,
        trim(object_code)                                             as object_code,
        initcap(trim(object))                                         as object_name,
        trim(sub_object_code)                                         as sub_object_code,
        initcap(trim(sub_object))                                     as sub_object_name,

        trim(fund_type_code)                                          as fund_type_code,
        initcap(trim(fund_type))                                      as fund_type_name,
        trim(fund_code)                                               as fund_code,
        initcap(trim(fund))                                           as fund_name,
        coalesce(nullif(trim(fund_category_code), ''), '0')           as fund_category_code,
        coalesce(nullif(initcap(trim(fund_category)), ''), 'Unspecified') as fund_category_name,

        cast(amount as number(18, 2))                                 as actual_amount,
        try_to_timestamp(data_as_of)                                  as data_as_of
    from source
)

select *
from cleaned
where fiscal_year between {{ var('min_fiscal_year') }} and {{ var('max_fiscal_year') }}