select city, customer_id, first_name || ' ' || last_name as name, lifetime_revenue,
       rank() over (partition by city order by lifetime_revenue desc) as rnk
from {{ ref('dim_customers') }}
qualify rnk <= 3
order by city, rnk
