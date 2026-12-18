SELECT
    100 + row_number() OVER (ORDER BY "product_id") AS prod_id,
    "product_id",
    "product_name",
    "category",
    "sub_category",
    "segment"
FROM (
    SELECT DISTINCT "product_id", "product_name", "category", "sub_category", "segment" FROM {{ ref('stg_orders') }}
) AS unique_products
