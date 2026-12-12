select
    order_id,
    customer_id,
    cast(order_date as date)                              as order_date,
    lower(trim(status))                                   as status,
    nullif(trim(coupon_code), '')                         as coupon_code,
    lower(trim(status)) in ('delivered', 'shipped')       as is_completed
from {{ ref('raw_orders') }}
