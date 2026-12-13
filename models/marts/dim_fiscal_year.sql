with years as (
    select row_number() over (order by seq4()) + {{ var('min_fiscal_year') }} - 1 as fiscal_year
    from table(generator(rowcount => {{ var('max_fiscal_year') }} - {{ var('min_fiscal_year') }} + 1))
)

select
    fiscal_year,
    fiscal_year - 1 as start_calendar_year,
    fiscal_year     as end_calendar_year,
    fiscal_year = {{ var('current_incomplete_fiscal_year') }} as is_partial_year
from years