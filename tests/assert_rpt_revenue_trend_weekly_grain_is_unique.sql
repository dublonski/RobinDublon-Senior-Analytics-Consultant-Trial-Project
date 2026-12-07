-- Exactly one row per week x channel x region.
select week_start_date, order_channel, order_region, count(*) as row_count
from {{ ref('rpt_revenue_trend_weekly') }}
group by 1, 2, 3
having count(*) > 1
