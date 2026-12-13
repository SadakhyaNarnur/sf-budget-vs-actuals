with latest as (
    select max(fiscal_year) as fiscal_year
    from {{ ref('dim_fiscal_year') }}
    where not is_partial_year
),

dept as (
    select
        f.fiscal_year,
        o.department_code,
        o.department_name,
        sum(f.budget_amount) as budget_amount,
        sum(f.actual_amount) as actual_amount
    from {{ ref('fct_budget_vs_actuals') }} f
    join latest l on f.fiscal_year = l.fiscal_year
    join {{ ref('dim_organization') }} o on f.organization_key = o.organization_key
    join {{ ref('dim_fund') }} fu on f.fund_key = fu.fund_key
    where f.revenue_or_spending = 'Spending'
      and fu.fund_category_code = '1'
        and fu.fund_type_code not in ('PSN_OTHR_EMP_BEN', 'AGNCY_FUNDS', 'INVEST_TRST_FUND', 'PVT_PURPS_TRST')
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