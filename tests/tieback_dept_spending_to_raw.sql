with raw_dept as (
    select cast(fiscal_year as integer)          as fiscal_year,
           trim(department_code)                 as department_code,
           sum(cast(amount as number(18, 2)))    as raw_amount
    from {{ source('raw_financial', 'spending_and_revenue') }}
    where cast(fiscal_year as integer) between {{ var('min_fiscal_year') }} and {{ var('max_fiscal_year') }}
      and initcap(trim(revenue_or_spending)) = 'Spending'
    group by 1, 2
),

report_dept as (
    select fiscal_year, department_code, sum(actual_amount) as report_amount
    from {{ ref('rpt_bva_by_department') }}
    where revenue_or_spending = 'Spending'
    group by 1, 2
)

select coalesce(r.fiscal_year, p.fiscal_year)         as fiscal_year,
       coalesce(r.department_code, p.department_code) as department_code,
       r.raw_amount,
       p.report_amount
from raw_dept r
full outer join report_dept p
  on r.fiscal_year = p.fiscal_year
 and r.department_code = p.department_code
where abs(coalesce(r.raw_amount, 0) - coalesce(p.report_amount, 0)) > 0.01