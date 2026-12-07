-- Category totals (built from fct_order_items) must equal order-level totals in fct_orders
-- for recognised orders. A difference would mean items were double counted or lost.
with report as (
    select sum(revenue) as revenue, sum(margin) as margin
    from {{ ref('rpt_category_margin') }}
),

source as (
    select sum(item_revenue) as revenue, sum(item_margin) as margin
    from {{ ref('fct_orders') }}
    where is_recognised
)

select r.revenue as report_revenue, s.revenue as source_revenue,
       r.margin as report_margin, s.margin as source_margin
from report as r
cross join source as s
where abs(r.revenue - s.revenue) > 0.01
   or abs(r.margin - s.margin) > 0.01
