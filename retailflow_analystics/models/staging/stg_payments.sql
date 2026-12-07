SELECT
    payment_id,
    order_id,
    LOWER(TRIM(payment_method)) AS payment_method,
    amount,
    LOWER(TRIM(payment_status)) AS payment_status

FROM {{ source('retailflow', 'payments') }}