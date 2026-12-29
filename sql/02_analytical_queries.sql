-- Databricks SQL. Run 01_schema_setup.sql and notebook 01 first.
CREATE SCHEMA IF NOT EXISTS workspace.olist_analytics;

-- Aggregate each one-to-many table before joining. Joining raw payments
-- to raw items would repeat item values for orders with multiple payments.
CREATE OR REPLACE TABLE workspace.olist_analytics.order_facts AS
WITH item_totals AS (
    SELECT
        order_id,
        COUNT(*) AS item_count,
        ROUND(SUM(total_item_value), 2) AS order_total
    FROM workspace.olist_clean.order_items
    GROUP BY order_id
),
payment_summary AS (
    SELECT
        order_id,
        -- Use the largest payment as the main payment type.
        MAX_BY(payment_type, NAMED_STRUCT(
            'amount', payment_value, 'sequence', -payment_sequential
        )) AS payment_type,
        MAX(payment_installments) AS installments
    FROM workspace.olist_clean.payments
    GROUP BY order_id
),
review_summary AS (
    SELECT order_id, AVG(review_score) AS review_score
    FROM workspace.olist_clean.reviews
    GROUP BY order_id
)
SELECT
    o.order_id,
    c.customer_unique_id,
    c.customer_state,
    c.customer_city,
    o.order_purchase_timestamp,
    DATE_TRUNC('month', o.order_purchase_timestamp) AS order_month,
    o.delivery_days,
    o.delivery_delay_days,
    i.item_count,
    i.order_total,
    p.payment_type,
    p.installments,
    r.review_score
FROM workspace.olist_clean.orders o
JOIN workspace.olist_clean.customers c ON o.customer_id = c.customer_id
JOIN item_totals i ON o.order_id = i.order_id
LEFT JOIN payment_summary p ON o.order_id = p.order_id
LEFT JOIN review_summary r ON o.order_id = r.order_id;

-- Check that each order appears once and totals match the item table
-- for orders included in the fact table.
WITH fact_check AS (
    SELECT COUNT(*) AS fact_rows,
           COUNT(DISTINCT order_id) AS distinct_orders,
           ROUND(SUM(order_total), 2) AS fact_total
    FROM workspace.olist_analytics.order_facts
),
item_check AS (
    SELECT ROUND(SUM(i.total_item_value), 2) AS item_total
    FROM workspace.olist_clean.order_items i
    LEFT SEMI JOIN workspace.olist_analytics.order_facts f
      ON i.order_id = f.order_id
)
SELECT * FROM fact_check CROSS JOIN item_check;

CREATE OR REPLACE TABLE workspace.olist_analytics.customer_rfm AS
WITH base AS (
    SELECT
        customer_unique_id,
        MAX(customer_state) AS customer_state,
        DATEDIFF(
            (SELECT MAX(order_purchase_timestamp) FROM workspace.olist_analytics.order_facts),
            MAX(order_purchase_timestamp)
        ) AS recency_days,
        COUNT(DISTINCT order_id) AS frequency,
        ROUND(SUM(order_total), 2) AS monetary_total,
        ROUND(AVG(review_score), 2) AS avg_review_score
    FROM workspace.olist_analytics.order_facts
    GROUP BY customer_unique_id
)
SELECT
    *,
    NTILE(5) OVER (ORDER BY recency_days DESC, customer_unique_id) AS r_score,
    NTILE(5) OVER (ORDER BY frequency ASC, customer_unique_id) AS f_score,
    NTILE(5) OVER (ORDER BY monetary_total ASC, customer_unique_id) AS m_score
FROM base;

CREATE OR REPLACE TABLE workspace.olist_analytics.monthly_sales AS
SELECT
    order_month,
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(DISTINCT customer_unique_id) AS unique_customers,
    ROUND(SUM(order_total), 2) AS total_revenue,
    ROUND(AVG(order_total), 2) AS avg_order_value
FROM workspace.olist_analytics.order_facts
GROUP BY order_month;

CREATE OR REPLACE TABLE workspace.olist_analytics.category_affinity AS
WITH cats AS (
    SELECT DISTINCT
        oi.order_id,
        p.product_category_name_english AS category
    FROM workspace.olist_clean.order_items oi
    JOIN workspace.olist_clean.products p ON oi.product_id = p.product_id
    WHERE p.product_category_name_english IS NOT NULL
      AND p.product_category_name_english != 'Uncategorized'
)
SELECT
    a.category AS category_a,
    b.category AS category_b,
    COUNT(*) AS pair_orders
FROM cats a
JOIN cats b ON a.order_id = b.order_id AND a.category < b.category
GROUP BY a.category, b.category;
