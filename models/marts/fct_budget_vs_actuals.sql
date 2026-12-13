with budget as (
    select
        organization_key,
        account_key,
        fund_key,
        fiscal_year,
        revenue_or_spending,
        sum(budget_amount) as budget_amount
    from {{ ref('fct_budget') }}
    group by 1, 2, 3, 4, 5
),

actuals as (
    select
        organization_key,
        account_key,
        fund_key,
        fiscal_year,
        revenue_or_spending,
        sum(actual_amount) as actual_amount
    from {{ ref('fct_actuals') }}
    group by 1, 2, 3, 4, 5
)

select
    coalesce(b.organization_key, a.organization_key) as organization_key,
    coalesce(b.account_key, a.account_key)           as account_key,
    coalesce(b.fund_key, a.fund_key)                 as fund_key,
    coalesce(b.fiscal_year, a.fiscal_year)           as fiscal_year,
    coalesce(b.revenue_or_spending, a.revenue_or_spending) as revenue_or_spending,
    coalesce(b.budget_amount, 0)                     as budget_amount,
    coalesce(a.actual_amount, 0)                     as actual_amount,
    coalesce(b.budget_amount, 0) - coalesce(a.actual_amount, 0) as variance_amount,
    round(coalesce(a.actual_amount, 0) / nullif(coalesce(b.budget_amount, 0), 0), 4) as pct_of_budget_used
from budget b
full outer join actuals a
    on  b.organization_key    = a.organization_key
    and b.account_key         = a.account_key
    and b.fund_key            = a.fund_key
    and b.fiscal_year         = a.fiscal_year
    and b.revenue_or_spending = a.revenue_or_spending