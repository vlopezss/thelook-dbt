select
    date_trunc(order_date, month) as month,
    round(sum(kept_revenue) / count(*), 2) as avg_order_value
from thelook_analytics.fct_orders
where order_date < date_trunc(current_date(), month)
    and order_status != 'Cancelled'
group by month
order by month
