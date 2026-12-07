select
    date_trunc(order_date, month) as month,
    round(sum(kept_revenue), 0) as revenue,
    count(*) as orders
from thelook_analytics.fct_orders
where order_date < date_trunc(current_date(), month)
group by month
order by month
