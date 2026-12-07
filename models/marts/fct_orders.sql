-- Grain: one row per order (6,000). Every order is kept, whatever its status, and flagged:
-- filter on is_recognised = true for recognised revenue and order volume.
-- Revenue, cost and margin come only from items that have a matching order (see Submission.md).

select
    order_id,
    customer_id,
    canonical_customer_id,
    order_status,
    order_status_group,
    is_recognised,
    customer_order_type,
    order_number,
    order_channel,
    order_region,
    currency,
    order_created_at,
    order_date,
    order_week,
    order_month,
    item_count,
    units,
    item_revenue,
    item_cost,
    item_margin

from {{ ref('int_orders__enriched') }}
