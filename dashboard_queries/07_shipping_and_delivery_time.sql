select
    date_trunc(order_date, month) as month,
    round(avg(days_to_ship), 1) as avg_days_to_ship,
    round(avg(days_to_deliver), 1) as avg_days_to_deliver
from thelook_analytics.fct_orders
where order_date < date_trunc(current_date(), month)
group by month
order by month
