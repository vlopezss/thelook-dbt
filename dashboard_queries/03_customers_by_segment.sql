select
    customer_segment,
    count(*) as customers,
    round(sum(lifetime_revenue), 0) as revenue
from thelook_analytics.dim_customers
group by customer_segment
order by customers desc
