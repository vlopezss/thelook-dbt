select
    p.category,
    count(*) as items_sold,
    round(100 * countif(f.item_status = 'Returned') / count(*), 1) as return_rate_pct
from thelook_analytics.fct_order_items as f
join thelook_analytics.dim_products as p
    on f.product_id = p.product_id
where f.item_status in ('Complete', 'Returned')
group by p.category
order by return_rate_pct desc
limit 8
