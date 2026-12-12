-- order-level money: items, discount implied by payment, shipping rule, cost and margin
with items as (
    select
        oi.order_id,
        sum(oi.line_amount)                as items_amount,
        sum(oi.quantity)                   as units,
        count(*)                           as lines,
        sum(oi.quantity * p.unit_cost)     as cost_amount
    from {{ ref('stg_order_items') }} oi
    join {{ ref('stg_products') }} p using (product_id)
    group by 1
),

pay as (
    select order_id, sum(amount_inr) as paid_amount, max(payment_method) as payment_method
    from {{ ref('stg_payments') }}
    group by 1
)

select
    i.order_id,
    i.items_amount,
    i.units,
    i.lines,
    i.cost_amount,
    case when i.items_amount >= 999 then 0 else 79 end           as shipping_fee,
    p.paid_amount,
    p.payment_method
from items i
left join pay p using (order_id)
