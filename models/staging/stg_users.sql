select                                        -- starts the list of columns to keep
    id as customer_id,                        -- renames id to customer_id so its meaning is clear everywhere
    age,                                      -- the customer's age
    gender,                                   -- the customer's gender, M or F in this dataset
    city,                                     -- the customer's city
    state,                                    -- the customer's state or region
    country,                                  -- the customer's country
    traffic_source as acquisition_channel,    -- how the customer first found the store, like Search or Email
    created_at as signed_up_at                -- when the account was created
from {{ source('thelook', 'users') }}         -- reads from the raw users table listed in _sources.yml
