select                                                            -- starts the list of columns
    session_id,                                                   -- one row per website visit, the grain of this table
    max(customer_id) as customer_id,                              -- the signed-in customer, empty for anonymous visits
    min(event_at) as session_started_at,                          -- when the visit began
    date(min(event_at)) as session_date,                          -- the day of the visit, links to dim_date
    max(traffic_source) as traffic_source,                        -- where the visit came from
    count(*) as event_count,                                      -- how many actions happened in the visit
    countif(event_type = 'product') as product_views,             -- how many product pages were viewed
    countif(event_type = 'cart') as cart_adds,                    -- how many times something was added to the cart
    countif(event_type = 'purchase') > 0 as converted             -- true if the visit ended in a purchase
from {{ ref('stg_events') }}                                      -- reads the cleaned website events model
group by session_id                                               -- collapses all actions into one row per visit
