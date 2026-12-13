select
    account_key,
    character_code,
    character_name,
    object_code,
    object_name,
    sub_object_code,
    sub_object_name
from {{ ref('int_dim_account') }}