select
    traffic_source,
    count(*) as sessions,
    round(100 * countif(converted) / count(*), 1) as conversion_rate_pct
from thelook_analytics.fct_sessions
group by traffic_source
order by conversion_rate_pct desc
