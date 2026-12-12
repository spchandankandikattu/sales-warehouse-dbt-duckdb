with m as (
    select
        order_month,
        count(*)                                                  as orders,
        count(*) filter (where is_completed)                      as completed_orders,
        count(*) filter (where status = 'cancelled')              as cancelled_orders,
        count(*) filter (where status = 'returned')               as returned_orders,
        count(distinct customer_id)                               as active_customers,
        count(distinct customer_id) filter (where customer_order_number = 1) as new_customers,
        sum(net_revenue)                                          as net_revenue,
        sum(gross_margin)                                         as gross_margin,
        sum(discount_amount)                                      as discounts
    from {{ ref('fct_orders') }}
    group by 1
)

select
    *,
    round(net_revenue / nullif(completed_orders, 0), 2)                         as avg_order_value,
    round(gross_margin / nullif(net_revenue, 0), 3)                             as margin_pct,
    round((cancelled_orders + returned_orders) / orders::double, 3)             as cancel_return_rate,
    round(net_revenue / lag(net_revenue) over (order by order_month) - 1, 3)    as revenue_mom,
    round(net_revenue / lag(net_revenue, 12) over (order by order_month) - 1, 3) as revenue_yoy
from m
order by order_month
