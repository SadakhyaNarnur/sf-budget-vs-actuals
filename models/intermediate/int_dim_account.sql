with all_accounts as (
    select character_code, character_name, object_code, object_name,
           sub_object_code, sub_object_name, fiscal_year
    from {{ ref('stg_budget') }}
    union all
    select character_code, character_name, object_code, object_name,
           sub_object_code, sub_object_name, fiscal_year
    from {{ ref('stg_actuals') }}
),

character_names as (
    select character_code, character_name
    from all_accounts
    qualify row_number() over (
        partition by character_code
        order by fiscal_year desc, character_name
    ) = 1
),

object_names as (
    select character_code, object_code, object_name
    from all_accounts
    qualify row_number() over (
        partition by character_code, object_code
        order by fiscal_year desc, object_name
    ) = 1
),

sub_object_names as (
    select character_code, object_code, sub_object_code, sub_object_name
    from all_accounts
    qualify row_number() over (
        partition by character_code, object_code, sub_object_code
        order by fiscal_year desc, sub_object_name
    ) = 1
),

combos as (
    select distinct character_code, object_code, sub_object_code
    from all_accounts
)

select
    {{ dbt_utils.generate_surrogate_key(['c.character_code', 'c.object_code', 'c.sub_object_code']) }}
        as account_key,
    c.character_code,
    ch.character_name,
    c.object_code,
    o.object_name,
    c.sub_object_code,
    s.sub_object_name
from combos c
left join character_names ch on c.character_code = ch.character_code
left join object_names o
    on c.character_code = o.character_code
   and c.object_code = o.object_code
left join sub_object_names s
    on c.character_code = s.character_code
   and c.object_code = s.object_code
   and c.sub_object_code = s.sub_object_code