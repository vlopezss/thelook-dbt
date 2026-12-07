select                                                            -- starts the list of columns
    date_day,                                                     -- one row per calendar day
    extract(year from date_day) as year,                          -- the year, like 2025
    extract(quarter from date_day) as quarter,                    -- the quarter, 1 to 4
    extract(month from date_day) as month,                        -- the month number, 1 to 12
    format_date('%B', date_day) as month_name,                    -- the month's name, like January
    date_trunc(date_day, month) as month_start,                   -- the first day of that month, handy for monthly charts
    format_date('%A', date_day) as day_name,                      -- the weekday's name, like Monday
    extract(dayofweek from date_day) in (1, 7) as is_weekend      -- true for Sunday (1) and Saturday (7)
from unnest(                                                      -- turns a list of dates into rows
    generate_date_array('2018-01-01', date_add(current_date(), interval 1 year))   -- every day from 2018 to one year from today
) as date_day                                                     -- names each generated day date_day
