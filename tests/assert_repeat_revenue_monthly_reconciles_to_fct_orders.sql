-- recognised_revenue in rpt_repeat_revenue_monthly (new + repeat + unknown) must equal recognised
-- revenue in fct_orders, and the month's four order types must add up to all its orders.
with report as (
    select
        sum(recognised_revenue) as recognised_revenue,
        sum(new_orders + repeat_orders + unknown_customer_orders + not_recognised_orders) as all_orders
    from {{ ref('rpt_repeat_revenue_monthly') }}
),

source as (
    select
        sum(if(is_recognised, item_revenue, 0)) as recognised_revenue,
        count(*) as all_orders
    from {{ ref('fct_orders') }}
)

select r.*, s.recognised_revenue as source_recognised_revenue, s.all_orders as source_all_orders
from report as r
cross join source as s
where abs(r.recognised_revenue - s.recognised_revenue) > 0.01
   or r.all_orders != s.all_orders
