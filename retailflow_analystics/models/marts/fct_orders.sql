WITH order_items AS (

    SELECT
        order_id,
        SUM(quantity) AS items_count,
        SUM(line_total) AS gross_amount

    FROM {{ ref('int_order_items_enriched') }}

    GROUP BY order_id

),

orders AS (

    SELECT
        order_id,
        customer_id,
        order_date,
        order_status

    FROM {{ ref('stg_orders') }}

)

SELECT
    o.order_id,
    o.customer_id,
    o.order_date,
    o.order_status,

    COALESCE(oi.items_count, 0) AS items_count, -- COALESCE if no items, set to 0
    COALESCE(oi.gross_amount, 0) AS gross_amount

FROM orders AS o

LEFT JOIN order_items AS oi
    ON o.order_id = oi.order_id