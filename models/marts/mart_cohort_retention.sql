-- share of each monthly cohort that placed a completed order N months after their first order
with activity as (
    select distinct
        c.cohort_month,
        o.customer_id,
        datediff('month', c.cohort_month, o.order_month) as months_since_first
    from {{ ref('fct_orders') }} o
    join {{ ref('dim_customers') }} c using (customer_id)
    where o.is_completed
),

sizes as (
    select cohort_month, count(distinct customer_id) as cohort_size
    from activity where months_since_first = 0 group by 1
)

select
    a.cohort_month,
    s.cohort_size,
    a.months_since_first,
    count(distinct a.customer_id)                                   as active_customers,
    round(count(distinct a.customer_id) / s.cohort_size::double, 3) as retention_rate
from activity a
join sizes s using (cohort_month)
group by 1, 2, 3
order by 1, 3
