SELECT
    product_id,
    product_name,
    category,
    price

FROM {{ ref('stg_products') }}


-- Grain : Each row represents a unique product, and we can use this table to analyze product performance, sales trends, and other relevant metrics