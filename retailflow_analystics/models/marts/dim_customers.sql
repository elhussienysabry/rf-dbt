SELECT
    customer_id,
    customer_name,
    email,
    country,
    created_at

FROM {{ ref('stg_customers') }}



-- each row here represents a unique customer, and we can use this table to analyze customer behavior, demographics, and other relevant metrics