SELECT
    "order_id",
    ("order_date")::date AS order_date,
    ("ship_date")::date AS ship_date,
    "ship_mode",
    "customer_id",
    "customer_name",
    "segment",
    "country",
    "city",
    "state",
    CASE
        WHEN "city" = 'Burlington' AND "postal_code" IS NULL THEN '05401'
        ELSE "postal_code"
    END AS postal_code,
    "region",
    "product_id",
    "category",
    "subcategory" AS sub_category,
    "product_name",
    "sales",
    "quantity",
    "discount",
    "profit"
FROM {{ source('stg', 'orders') }}
