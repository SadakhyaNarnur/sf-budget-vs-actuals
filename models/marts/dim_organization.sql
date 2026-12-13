select
    organization_key,
    org_group_code,
    org_group_name,
    department_code,
    department_name,
    program_code,
    program_name
from {{ ref('int_dim_organization') }}