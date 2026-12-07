select                                                            -- starts the list of columns
    product_id,                                                   -- the product's ID, the key other tables join on
    product_name,                                                 -- its name
    brand,                                                        -- its brand
    category,                                                     -- its type, like Jeans
    department,                                                   -- Men or Women
    cost,                                                         -- what the store paid per unit
    retail_price,                                                 -- the list price per unit
    retail_price - cost as unit_margin                            -- profit per unit if sold at list price
from {{ ref('stg_products') }}                                    -- reads the cleaned products model
