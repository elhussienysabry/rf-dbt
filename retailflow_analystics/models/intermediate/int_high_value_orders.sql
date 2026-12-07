SELECT
    order_id,
    customer_id,
    order_date,
    order_status,
    gross_amount

FROM {{ ref('fct_orders') }}

WHERE gross_amount >= {{ var('minimum_order_amount') }}