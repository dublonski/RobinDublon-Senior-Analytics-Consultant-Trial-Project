-- rpt_revenue_trend_weekly must sum to the same recognised orders and revenue as fct_orders
-- over the same 90-day window. Returns a row (a failure) if either differs.
{% set window_end = "date('" ~ var('analysis_end_date') ~ "')" %}
{% set window_start = "date_sub(" ~ window_end ~ ", interval " ~ (var('analysis_window_days') - 1) ~ " day)" %}

with report as (
    select sum(recognised_orders) as orders, sum(recognised_revenue) as revenue
    from {{ ref('rpt_revenue_trend_weekly') }}
),

source as (
    select count(*) as orders, sum(item_revenue) as revenue
    from {{ ref('fct_orders') }}
    where is_recognised
      and order_date between {{ window_start }} and {{ window_end }}
)

select r.orders as report_orders, s.orders as source_orders,
       r.revenue as report_revenue, s.revenue as source_revenue
from report as r
cross join source as s
where r.orders != s.orders
   or abs(r.revenue - s.revenue) > 0.01
