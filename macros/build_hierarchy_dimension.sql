{% macro build_hierarchy_dimension(levels, key_name) %}

{%- set codes = levels | map(attribute='code') | list -%}
{%- set key_cols = [] -%}
{%- for c in codes -%}{%- do key_cols.append('c.' ~ c) -%}{%- endfor -%}

with stacked as (
    {% for model in ['stg_budget', 'stg_actuals'] %}
    select
        {% for l in levels %}{{ l.code }}, {{ l.name }}, {% endfor %}
        fiscal_year
    from {{ ref(model) }}
    {% if not loop.last %}union all{% endif %}
    {% endfor %}
),

{% for l in levels %}
names_{{ loop.index }} as (
    select {{ l.partition_by | join(', ') }}, {{ l.name }}
    from stacked
    qualify row_number() over (
        partition by {{ l.partition_by | join(', ') }}
        order by fiscal_year desc, {{ l.name }}
    ) = 1
),
{% endfor %}

combos as (
    select distinct {{ codes | join(', ') }}
    from stacked
)

select
    {{ dbt_utils.generate_surrogate_key(key_cols) }} as {{ key_name }},
    {% for l in levels %}
    c.{{ l.code }},
    n{{ loop.index }}.{{ l.name }}{% if not loop.last %},{% endif %}
    {% endfor %}
from combos c
{% for l in levels %}
left join names_{{ loop.index }} n{{ loop.index }}
    on {% for p in l.partition_by %}c.{{ p }} = n{{ loop.index }}.{{ p }}{% if not loop.last %} and {% endif %}{% endfor %}
{% endfor %}

{% endmacro %}