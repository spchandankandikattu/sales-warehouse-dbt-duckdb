select
    product_id,
    product_name,
    category,
    list_price,
    unit_cost,
    cast(launched_on as date) as launched_on
from {{ ref('raw_products') }}
