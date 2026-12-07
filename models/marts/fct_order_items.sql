select                                                            -- starts the list of columns
    oi.order_item_id,                                             -- one row per item sold, the grain of this table
    oi.order_id,                                                  -- the order it belongs to
    oi.customer_id,                                               -- links to dim_customers
    oi.product_id,                                                -- links to dim_products
    date(oi.ordered_at) as order_date,                            -- the order day, links to dim_date
    oi.item_status,                                               -- Processing, Shipped, Complete, Cancelled, or Returned
    oi.sale_price,                                                -- revenue from this item
    p.cost,                                                       -- what the store paid for it
    oi.sale_price - p.cost as gross_profit,                       -- revenue minus cost for this item
    oi.item_status in ('Cancelled', 'Returned') as is_lost_sale   -- true if the store did not keep the money
from {{ ref('stg_order_items') }} as oi                           -- reads the cleaned order items, nicknamed oi
left join {{ ref('stg_products') }} as p                          -- adds each product's cost, nicknamed p
    on oi.product_id = p.product_id                               -- matches each item to its product
