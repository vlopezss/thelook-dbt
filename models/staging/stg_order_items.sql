select                                        -- starts the list of columns to keep
    id as order_item_id,                      -- renames id to order_item_id, one per item sold
    order_id,                                 -- the order this item belongs to
    user_id as customer_id,                   -- the customer who bought it
    product_id,                               -- which product was sold
    status as item_status,                    -- where this item stands, like Complete or Cancelled
    sale_price,                               -- the price the customer paid for this item
    created_at as ordered_at,                 -- when the item was ordered
    returned_at                               -- when it was returned, empty if never returned
from {{ source('thelook', 'order_items') }}   -- reads from the raw order_items table
