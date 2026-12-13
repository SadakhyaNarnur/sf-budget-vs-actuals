with raw_totals as (
    select cast(fiscal_year as integer)          as fiscal_year,
           initcap(trim(revenue_or_spending))    as revenue_or_spending,
           sum(cast(amount as number(18, 2)))    as raw_amount
    from {{ source('raw_financial', 'spending_and_revenue') }}
    where cast(fiscal_year as integer) between {{ var('min_fiscal_year') }} and {{ var('max_fiscal_year') }}
    group by 1, 2
),

model_totals as (
    select fiscal_year, revenue_or_spending, sum(actual_amount) as model_amount
    from {{ ref('fct_budget_vs_actuals') }}
    group by 1, 2
)

select coalesce(r.fiscal_year, m.fiscal_year)                 as fiscal_year,
       coalesce(r.revenue_or_spending, m.revenue_or_spending) as revenue_or_spending,
       r.raw_amount,
       m.model_amount
from raw_totals r
full outer join model_totals m
  on r.fiscal_year = m.fiscal_year
 and r.revenue_or_spending = m.revenue_or_spending
where abs(coalesce(r.raw_amount, 0) - coalesce(m.model_amount, 0)) > 0.01