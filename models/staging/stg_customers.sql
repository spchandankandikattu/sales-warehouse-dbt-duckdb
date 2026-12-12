-- one row per customer: the raw table has duplicate rows from a CRM re-import (same customer, signup a day later)
with source as (
    select * from {{ ref('raw_customers') }}
),

cleaned as (
    select
        customer_id,
        trim(first_name)                    as first_name,
        trim(last_name)                     as last_name,
        lower(trim(email))                  as email,
        city,
        state,
        cast(signup_date as date)           as signup_date,
        acquisition_channel,
        row_number() over (partition by customer_id order by signup_date) as rn
    from source
)

select * exclude (rn)
from cleaned
where rn = 1
