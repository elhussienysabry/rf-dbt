SELECT
    product_id,
    TRIM(product_name) AS product_name,
    TRIM(category) AS category,
    price

FROM {{ source('retailflow', 'products') }}