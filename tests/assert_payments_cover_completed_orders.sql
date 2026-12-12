-- every delivered/shipped order must have a payment, and no order may be paid more than items + shipping
select order_id, paid_amount, items_amount, shipping_fee
from {{ ref('fct_orders') }}
where (is_completed and paid_amount = 0)
   or paid_amount > items_amount + shipping_fee + 1
