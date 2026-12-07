select                                        -- starts the list of columns to keep
    order_id,                                 -- the unique ID of each order
    user_id as customer_id,                   -- renames user_id to match customer_id in stg_users
    status as order_status,                   -- where the order stands, like Shipped or Returned
    num_of_item as item_count,                -- how many items are in the order
    created_at as ordered_at,                 -- when the order was placed
    shipped_at,                               -- when it shipped, empty if not yet shipped
    delivered_at,                             -- when it arrived, empty if not yet delivered
    returned_at                               -- when it was returned, empty if never returned
from {{ source('thelook', 'orders') }}        -- reads from the raw orders table
