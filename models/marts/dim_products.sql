with sales as (
    select
        product_id,
        sum(quantity) filter (where is_completed)       as units_sold,
        sum(line_amount) filter (where is_completed)    as revenue,
        sum(line_amount - line_cost) filter (where is_completed) as margin
    from {{ ref('fct_order_items') }}
    group by 1
)

select
    p.*,
    round(1 - p.unit_cost / p.list_price, 3)                     as list_margin_pct,
    coalesce(s.units_sold, 0)                                    as units_sold,
    coalesce(s.revenue, 0)                                       as revenue,
    coalesce(s.margin, 0)                                        as margin,
    rank() over (partition by p.category order by s.revenue desc nulls last) as rank_in_category
from {{ ref('stg_products') }} p
left join sales s using (product_id)
