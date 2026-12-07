-- Each customer (after merging duplicates) has exactly one 'new' order, and their order_numbers run 1..n with no gaps.
select
    canonical_customer_id,
    countif(customer_order_type = 'new') as new_orders,
    max(order_number) as max_order_number,
    count(*) as recognised_orders
from {{ ref('fct_orders') }}
where customer_order_type in ('new', 'repeat')
group by 1
having countif(customer_order_type = 'new') != 1
    or max(order_number) != count(*)
