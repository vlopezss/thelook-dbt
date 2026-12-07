select                                        -- starts the list of columns to keep
    id as event_id,                           -- the unique ID of each website action
    user_id as customer_id,                   -- the signed-in customer, empty for anonymous visitors
    session_id,                               -- groups all actions from one visit to the site
    sequence_number,                          -- the order of this action within its visit, 1 is first
    event_type,                               -- what happened: home, department, product, cart, purchase, or cancel
    traffic_source,                           -- where the visit came from, like Adwords or Email
    browser,                                  -- the visitor's web browser
    created_at as event_at                    -- when the action happened
from {{ source('thelook', 'events') }}        -- reads from the raw events table
