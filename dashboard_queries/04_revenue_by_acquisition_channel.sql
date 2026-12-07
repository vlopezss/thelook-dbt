select
    c.acquisition_channel,
    count(distinct f.customer_id) as buyers,
    round(sum(f.kept_revenue), 0) as revenue,
    round(sum(f.kept_revenue) / count(distinct f.customer_id), 2) as revenue_per_buyer
from thelook_analytics.fct_orders as f
join thelook_analytics.dim_customers as c
    on f.customer_id = c.customer_id
group by c.acquisition_channel
order by revenue desc
