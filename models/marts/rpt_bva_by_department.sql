select
    f.fiscal_year,
    fy.is_partial_year,
    o.org_group_code,
    o.org_group_name,
    o.department_code,
    o.department_name,
    f.revenue_or_spending,
    sum(f.budget_amount)                                              as budget_amount,
    sum(f.actual_amount)                                              as actual_amount,
    sum(f.budget_amount) - sum(f.actual_amount)                       as variance_amount,
    round(sum(f.actual_amount) / nullif(sum(f.budget_amount), 0), 4)  as pct_of_budget_used
from {{ ref('fct_budget_vs_actuals') }} f
join {{ ref('dim_organization') }} o on f.organization_key = o.organization_key
join {{ ref('dim_fiscal_year') }} fy on f.fiscal_year = fy.fiscal_year
group by 1, 2, 3, 4, 5, 6, 7