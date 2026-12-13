with latest as (
    select max(fiscal_year) as fiscal_year
    from {{ ref('dim_fiscal_year') }}
    where not is_partial_year
),

dept as (
    select
        r.fiscal_year,
        r.department_code,
        r.department_name,
        sum(r.budget_amount) as budget_amount,
        sum(r.actual_amount) as actual_amount
    from {{ ref('rpt_bva_by_department') }} r
    join latest l on r.fiscal_year = l.fiscal_year
    where r.revenue_or_spending = 'Spending'
    group by 1, 2, 3
)

select
    fiscal_year,
    department_code,
    department_name,
    budget_amount,
    actual_amount,
    actual_amount - budget_amount                                as over_budget_amount,
    round(actual_amount / nullif(budget_amount, 0), 4)           as pct_of_budget_used,
    rank() over (order by actual_amount - budget_amount desc)    as most_over_rank,
    rank() over (order by actual_amount - budget_amount asc)     as most_under_rank
from dept