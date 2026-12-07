-- Q2: revenue, cost and product margin by product category, for recognised (completed or shipped)
-- order items across the full history (2025-10-08 to 2026-04-07).
-- Grain: one row per product_category. 'Uncategorised' = products with a NULL or blank category.
-- Margin = price actually paid minus quantity * current product cost. Shipping, discounts,
-- returns and cost history are not in the source data.

with items as (

    select * from {{ ref('fct_order_items') }}
    where is_recognised

),

by_category as (

    select
        product_category,
        count(distinct order_id) as recognised_orders,
        count(*) as order_items,
        sum(quantity) as units,
        sum(item_revenue) as revenue,
        sum(item_cost) as cost,
        sum(item_margin) as margin,
        min(order_date) as first_order_date,
        max(order_date) as last_order_date
    from items
    group by 1

)

select
    product_category,
    recognised_orders,
    order_items,
    units,
    revenue,
    cost,
    margin,
    safe_divide(margin, revenue) as margin_pct,
    safe_divide(margin, sum(margin) over ()) as share_of_total_margin,
    safe_divide(revenue, sum(revenue) over ()) as share_of_total_revenue,
    rank() over (order by margin desc) as margin_rank,
    first_order_date,
    last_order_date

from by_category
