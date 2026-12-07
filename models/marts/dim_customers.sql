with orders_per_customer as (                                     -- a temporary step that summarizes each customer's purchases
    select                                                        -- starts the list of summary columns
        customer_id,                                              -- one row per customer
        min(ordered_at) as first_order_at,                        -- the date of their first purchase
        max(ordered_at) as last_order_at,                         -- the date of their most recent purchase
        count(distinct order_id) as lifetime_orders,              -- how many separate orders they placed
        sum(sale_price) as lifetime_revenue                       -- the total they spent
    from {{ ref('stg_order_items') }}                             -- reads the cleaned order items model
    where item_status not in ('Cancelled', 'Returned')            -- counts only items the customer kept
    group by customer_id                                          -- collapses all items into one row per customer
)

select                                                            -- starts the final list of columns
    u.customer_id,                                                -- the customer's ID, the key other tables join on
    u.age,                                                        -- their age
    u.gender,                                                     -- their gender
    u.city,                                                       -- their city
    u.state,                                                      -- their state or region
    u.country,                                                    -- their country
    u.acquisition_channel,                                        -- how they first found the store
    u.signed_up_at,                                               -- when they created an account
    o.first_order_at,                                             -- their first purchase, empty if they never bought
    o.last_order_at,                                              -- their latest purchase, empty if they never bought
    coalesce(o.lifetime_orders, 0) as lifetime_orders,            -- order count, with 0 instead of empty for non-buyers
    coalesce(o.lifetime_revenue, 0) as lifetime_revenue,          -- total spent, with 0 instead of empty for non-buyers
    case                                                          -- starts a rule that labels each customer
        when o.lifetime_orders > 1 then 'Repeat'                  -- bought more than once
        when o.lifetime_orders = 1 then 'One-time'                -- bought exactly once
        else 'No purchases'                                       -- signed up but never bought
    end as customer_segment                                       -- names the label column
from {{ ref('stg_users') }} as u                                  -- starts from every customer, nicknamed u
left join orders_per_customer as o                                -- adds purchase totals, keeping customers with none
    on u.customer_id = o.customer_id                              -- matches each customer to their own totals
