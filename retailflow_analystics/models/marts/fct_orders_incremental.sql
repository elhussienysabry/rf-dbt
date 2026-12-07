{{
    config(
        materialized='incremental',
        unique_key='order_id'
    )
}}

SELECT
    order_id,
    customer_id,
    order_date,
    order_status,
    items_count,
    gross_amount

FROM {{ ref('fct_orders') }}

{% if is_incremental() %}

WHERE order_date > (
    SELECT COALESCE(MAX(order_date), '1900-01-01'::timestamp)
    FROM {{ this }}
)

{% endif %}