-- Q3: monthly revenue split by customer order type, and the share that comes from repeat customers.
-- Grain: one row per calendar month of order_date.
--   new            = the customer's first valid (completed or shipped) order
--   repeat         = a valid order from a customer with an earlier valid order
--   unknown        = a valid order with a NULL customer_id (in recognised revenue, but can't be classed)
--   not_recognised = cancelled, refunded or unconfirmed orders (shown for context, NOT in recognised revenue)
-- Primary metric: repeat_revenue / recognised_revenue (denominator includes 'unknown').

with orders as (

    select * from {{ ref('fct_orders') }}

),

data_range as (

    select
        date_trunc(min(order_date), month) as first_month,
        date_trunc(max(order_date), month) as last_month
    from orders

),

monthly as (

    select
        order_month,
        sum(if(customer_order_type = 'new', item_revenue, 0)) as new_revenue,
        sum(if(customer_order_type = 'repeat', item_revenue, 0)) as repeat_revenue,
        sum(if(customer_order_type = 'unknown', item_revenue, 0)) as unknown_customer_revenue,
        sum(if(customer_order_type = 'not_recognised', item_revenue, 0)) as not_recognised_order_value,
        countif(customer_order_type = 'new') as new_orders,
        countif(customer_order_type = 'repeat') as repeat_orders,
        countif(customer_order_type = 'unknown') as unknown_customer_orders,
        countif(customer_order_type = 'not_recognised') as not_recognised_orders,
        count(distinct if(customer_order_type = 'repeat', canonical_customer_id, null)) as repeat_customers,
        count(distinct if(customer_order_type in ('new', 'repeat'), canonical_customer_id, null)) as purchasing_customers
    from orders
    group by 1

)

select
    m.order_month,
    m.new_revenue,
    m.repeat_revenue,
    m.unknown_customer_revenue,
    m.new_revenue + m.repeat_revenue + m.unknown_customer_revenue as recognised_revenue,
    m.not_recognised_order_value,
    safe_divide(m.repeat_revenue, m.new_revenue + m.repeat_revenue + m.unknown_customer_revenue)
        as repeat_share_of_recognised_revenue,
    safe_divide(m.repeat_revenue, m.new_revenue + m.repeat_revenue)
        as repeat_share_of_identified_revenue,
    m.new_orders,
    m.repeat_orders,
    m.unknown_customer_orders,
    m.not_recognised_orders,
    m.repeat_customers,
    m.purchasing_customers,
    m.order_month in (r.first_month, r.last_month) as is_partial_month,
    m.order_month = r.first_month as is_first_month_of_history

from monthly as m
cross join data_range as r
