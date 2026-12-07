select                                        -- starts the list of columns to keep
    id as product_id,                         -- renames id to product_id
    name as product_name,                     -- the product's name
    brand,                                    -- the brand that makes it
    category,                                 -- the product type, like Jeans or Sweaters
    department,                               -- Men or Women
    cost,                                     -- what the store paid for one unit
    retail_price                              -- the list price for one unit
from {{ source('thelook', 'products') }}      -- reads from the raw products table
