-- Grain: one row per order item that has a matching order (12,630 of 12,882 raw items).
-- Both joins are many-to-one onto unique keys (order_id, product_id), so row count = item count.

with order_items as (

    select * from {{ ref('stg_trial_ecommerce__order_items') }}

),

orders as (

    select * from {{ ref('stg_trial_ecommerce__orders') }}

),

products as (

    select * from {{ ref('stg_trial_ecommerce__products') }}

)

select
    oi.order_item_id,
    oi.order_id,
    oi.product_id,
    p.sku,
    p.product_name,
    p.product_category,
    p.is_active as is_product_active,
    o.order_status_group,
    o.is_recognised,
    o.order_channel,
    o.order_region,
    o.order_date,
    o.order_week,
    date_trunc(o.order_date, month) as order_month,
    oi.quantity,
    oi.unit_price,
    p.list_price,
    p.unit_cost,
    oi.total_price as item_revenue,
    oi.quantity * p.unit_cost as item_cost,
    oi.total_price - oi.quantity * p.unit_cost as item_margin

from order_items as oi
-- The inner join removes the 252 items with no matching order.
inner join orders as o
    on oi.order_id = o.order_id
inner join products as p
    on oi.product_id = p.product_id
