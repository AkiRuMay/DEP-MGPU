SELECT
    100 + row_number() OVER (ORDER BY "ship_mode") AS ship_id,
    "ship_mode"
FROM (
    SELECT DISTINCT "ship_mode" FROM {{ ref('stg_orders') }}
) AS unique_shipping_modes
