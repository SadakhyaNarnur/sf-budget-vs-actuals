select
    fund_key,
    fund_type_code,
    fund_type_name,
    fund_code,
    fund_name,
    fund_category_code,
    fund_category_name
from {{ ref('int_dim_fund') }}