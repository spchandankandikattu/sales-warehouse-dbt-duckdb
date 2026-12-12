select
    payment_id,
    order_id,
    payment_method,
    round({{ normalise_amount('amount', 'currency_unit') }}, 2) as amount_inr
from {{ ref('raw_payments') }}
