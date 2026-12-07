SELECT
    order_id,
    customer_id,
    order_date,
    LOWER(TRIM(status)) AS order_status

FROM {{ source('retailflow', 'orders') }}