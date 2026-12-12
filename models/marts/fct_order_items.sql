select
    oi.order_item_id,
    oi.order_id,
    o.customer_id,
    o.order_date,
    oi.product_id,
    p.category,
    oi.quantity,
    oi.unit_price,
    oi.line_amount,
    oi.quantity * p.unit_cost                      as line_cost,
    round(1 - oi.unit_price / p.list_price, 3)     as price_vs_list,
    o.is_completed
from {{ ref('stg_order_items') }} oi
join {{ ref('stg_orders') }} o using (order_id)
join {{ ref('stg_products') }} p using (product_id)
