SELECT *
FROM {{ ref('int_order_items_enriched') }}
WHERE line_total != quantity * unit_price