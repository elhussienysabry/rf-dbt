SELECT *
FROM {{ ref('int_order_items_enriched') }}
WHERE quantity <= 0
   OR unit_price < 0
   OR line_total < 0