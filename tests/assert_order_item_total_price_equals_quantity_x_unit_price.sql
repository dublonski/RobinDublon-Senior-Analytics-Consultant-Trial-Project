-- Revenue is taken from total_price. This fails if any item's total_price differs
-- from quantity * unit_price by more than 1p, which would mean the source definition has changed.
select
    order_item_id,
    quantity,
    unit_price,
    total_price
from {{ ref('stg_trial_ecommerce__order_items') }}
where abs(total_price - quantity * unit_price) > 0.01
