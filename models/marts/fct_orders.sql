with order_revenue as (                                                   -- a temporary step that totals the money from each order
    select                                                                -- starts the list of summary columns
        order_id,                                                         -- one row per order
        sum(sale_price) as order_revenue,                                 -- the total price of every item in the order
        sum(case when item_status in ('Cancelled', 'Returned') then 0 else sale_price end) as kept_revenue   -- the total, counting only items the customer kept
    from {{ ref('stg_order_items') }}                                     -- reads the cleaned order items model
    group by order_id                                                     -- collapses all items into one row per order
)

select                                                                    -- starts the final list of columns
    o.order_id,                                                           -- one row per order, the grain of this table
    o.customer_id,                                                        -- links to dim_customers
    date(o.ordered_at) as order_date,                                     -- the order day, links to dim_date
    o.order_status,                                                       -- Processing, Shipped, Complete, Cancelled, or Returned
    o.item_count,                                                         -- how many items were in the order
    r.order_revenue,                                                      -- the full value of the order
    r.kept_revenue,                                                       -- the value after cancellations and returns
    o.ordered_at,                                                         -- when the order was placed
    o.shipped_at,                                                         -- when it shipped, empty if it has not shipped
    o.delivered_at,                                                       -- when it arrived, empty if it has not arrived
    o.returned_at,                                                        -- when it was returned, empty if never returned
    round(timestamp_diff(o.shipped_at, o.ordered_at, hour) / 24, 1) as days_to_ship,        -- days from order to shipping, like 1.5; empty if not shipped
    round(timestamp_diff(o.delivered_at, o.shipped_at, hour) / 24, 1) as days_in_transit,   -- days from shipping to arrival; empty if not delivered
    round(timestamp_diff(o.delivered_at, o.ordered_at, hour) / 24, 1) as days_to_deliver,   -- total days from order to arrival; empty if not delivered
    o.returned_at is not null as is_returned                              -- true if the order was sent back
from {{ ref('stg_orders') }} as o                                         -- starts from every order, nicknamed o
left join order_revenue as r                                              -- adds each order's revenue totals
    on o.order_id = r.order_id                                            -- matches each order to its own totals
