with orders as (select * from {{ ref('stg_orders') }}),
totals as (select * from {{ ref('int_order_totals') }})

select
    o.order_id,
    o.customer_id,
    o.order_date,
    date_trunc('month', o.order_date)::date                         as order_month,
    o.status,
    o.is_completed,
    o.coupon_code,
    t.payment_method,
    t.units,
    t.items_amount,
    t.shipping_fee,
    coalesce(t.paid_amount, 0)                                      as paid_amount,
    greatest(t.items_amount + t.shipping_fee - coalesce(t.paid_amount, 0), 0) as discount_amount,
    case when o.is_completed then coalesce(t.paid_amount, 0) - t.shipping_fee else 0 end as net_revenue,
    case when o.is_completed then coalesce(t.paid_amount, 0) - t.shipping_fee - t.cost_amount else 0 end as gross_margin,
    row_number() over (partition by o.customer_id order by o.order_date, o.order_id) as customer_order_number
from orders o
join totals t using (order_id)
