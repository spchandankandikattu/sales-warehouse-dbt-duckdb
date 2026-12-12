with orders as (
    select
        customer_id,
        count(*) filter (where is_completed)                     as completed_orders,
        count(*) filter (where status = 'returned')              as returned_orders,
        sum(net_revenue)                                         as lifetime_revenue,
        sum(gross_margin)                                        as lifetime_margin,
        min(order_date)                                          as first_order_date,
        max(order_date) filter (where is_completed)              as last_order_date
    from {{ ref('fct_orders') }}
    group by 1
),

max_date as (select max(order_date) as d from {{ ref('fct_orders') }})

select
    c.customer_id,
    c.first_name,
    c.last_name,
    c.email,
    c.city,
    c.state,
    c.signup_date,
    c.acquisition_channel,
    coalesce(o.completed_orders, 0)                       as completed_orders,
    coalesce(o.returned_orders, 0)                        as returned_orders,
    coalesce(o.lifetime_revenue, 0)                       as lifetime_revenue,
    coalesce(o.lifetime_margin, 0)                        as lifetime_margin,
    o.first_order_date,
    o.last_order_date,
    date_trunc('month', o.first_order_date)::date         as cohort_month,
    datediff('day', o.last_order_date, m.d)               as days_since_last_order,
    case
        when o.completed_orders is null or o.completed_orders = 0 then 'never purchased'
        when datediff('day', o.last_order_date, m.d) > 365 then 'lapsed'
        when o.completed_orders >= 4 then 'loyal'
        when o.completed_orders >= 2 then 'repeat'
        else 'one-time'
    end                                                   as customer_segment
from {{ ref('stg_customers') }} c
left join orders o using (customer_id)
cross join max_date m
