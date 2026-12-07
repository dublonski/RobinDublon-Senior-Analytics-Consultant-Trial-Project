-- Grain: one row per order in stg_trial_ecommerce__orders (6,000 rows).
-- Adds item revenue, product cost and margin, the canonical customer, and each customer's
-- valid-order sequence number (order_number), from which new and repeat orders are flagged.

with orders as (

    select * from {{ ref('stg_trial_ecommerce__orders') }}

),

order_items as (

    select * from {{ ref('stg_trial_ecommerce__order_items') }}

),

products as (

    -- product_id is unique (tested in staging), so this join is many-to-one.
    select product_id, unit_cost from {{ ref('stg_trial_ecommerce__products') }}

),

customer_map as (

    -- customer_id is unique here (tested), so this join is many-to-one.
    select customer_id, canonical_customer_id from {{ ref('int_customers__canonical') }}

),

-- 1) Aggregate items to ORDER grain before joining to orders, so the join can't fan out.
--    The inner join to orders removes the 252 items with no matching order: they never reach this model.
order_item_totals as (

    select
        oi.order_id,
        count(*) as item_count,
        sum(oi.quantity) as units,
        sum(oi.total_price) as item_revenue,             -- price actually paid (quantity * unit_price)
        sum(oi.quantity * p.unit_cost) as item_cost      -- current product cost only; no cost history
    from order_items as oi
    inner join orders as o
        on oi.order_id = o.order_id
    inner join products as p
        on oi.product_id = p.product_id
    group by 1

),

-- 2) One row per order: orders left join (one row per order) item totals, left join the customer map.
joined as (

    select
        o.order_id,
        o.customer_id,
        cm.canonical_customer_id,
        o.order_status,
        o.order_status_group,
        o.is_recognised,
        o.order_channel,
        o.order_region,
        o.currency,
        o.order_created_at,
        o.order_date,
        o.order_week,
        date_trunc(o.order_date, month) as order_month,
        coalesce(t.item_count, 0) as item_count,
        coalesce(t.units, 0) as units,
        coalesce(t.item_revenue, 0) as item_revenue,
        coalesce(t.item_cost, 0) as item_cost,
        coalesce(t.item_revenue, 0) - coalesce(t.item_cost, 0) as item_margin
    from orders as o
    left join order_item_totals as t
        on o.order_id = t.order_id
    left join customer_map as cm
        on o.customer_id = cm.customer_id

),

-- 3) Sequence only VALID orders (completed or shipped) with a known customer.
--    Cancelled, refunded and unconfirmed orders never count as a customer's earlier order.
valid_order_sequence as (

    select
        order_id,
        row_number() over (
            partition by canonical_customer_id
            order by order_created_at, order_id
        ) as order_number
    from joined
    where is_recognised
      and canonical_customer_id is not null

)

select
    j.*,
    s.order_number,
    case
        when not j.is_recognised then 'not_recognised'
        when j.canonical_customer_id is null then 'unknown'
        when s.order_number = 1 then 'new'
        else 'repeat'
    end as customer_order_type

from joined as j
left join valid_order_sequence as s
    on j.order_id = s.order_id
