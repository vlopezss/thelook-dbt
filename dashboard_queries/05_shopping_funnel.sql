select '1. Visited site' as step, count(*) as sessions
from thelook_analytics.fct_sessions
union all
select '2. Viewed a product', countif(product_views > 0)
from thelook_analytics.fct_sessions
union all
select '3. Added to cart', countif(cart_adds > 0)
from thelook_analytics.fct_sessions
union all
select '4. Purchased', countif(converted)
from thelook_analytics.fct_sessions
order by step
