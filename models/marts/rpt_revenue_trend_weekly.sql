-- Q1: recognised revenue and order volume per week, by order channel and region,
-- over the var('analysis_window_days') days ending var('analysis_end_date'), both days included.
-- Grain: one row per week x order_channel x order_region that has at least one recognised order.
-- Weeks are ISO weeks (Monday start); the first and last weeks can be partial (see days_in_window).

{% set window_end = "date('" ~ var('analysis_end_date') ~ "')" %}
{% set window_start = "date_sub(" ~ window_end ~ ", interval " ~ (var('analysis_window_days') - 1) ~ " day)" %}

with orders as (

    select *
    from {{ ref('fct_orders') }}
    where is_recognised
      and order_date between {{ window_start }} and {{ window_end }}

),

weekly as (

    select
        order_week as week_start_date,
        order_channel,
        order_region,
        count(*) as recognised_orders,
        sum(units) as units,
        sum(item_revenue) as recognised_revenue
    from orders
    group by 1, 2, 3

)

select
    week_start_date,
    order_channel,
    order_region,
    recognised_orders,
    units,
    recognised_revenue,
    safe_divide(recognised_revenue, recognised_orders) as average_order_value,
    date_diff(
        least(date_add(week_start_date, interval 6 day), {{ window_end }}),
        greatest(week_start_date, {{ window_start }}),
        day
    ) + 1 as days_in_window,
    {{ window_start }} as window_start_date,
    {{ window_end }} as window_end_date

from weekly
