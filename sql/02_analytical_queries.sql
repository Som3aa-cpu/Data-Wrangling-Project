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
    NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
    NTILE(5) OVER (ORDER BY frequency ASC) AS f_score,
    NTILE(5) OVER (ORDER BY monetary_total ASC) AS m_score
FROM base;

CREATE OR REPLACE TABLE workspace.olist_analytics.monthly_sales AS
SELECT
    order_month,
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(DISTINCT customer_unique_id) AS unique_customers,
    ROUND(SUM(order_total), 2) AS total_revenue,
    ROUND(AVG(order_total), 2) AS avg_order_value
FROM workspace.olist_analytics.order_facts
GROUP BY order_month
ORDER BY order_month;


CREATE OR REPLACE TABLE workspace.olist_analytics.category_affinity AS
WITH cats AS (
    SELECT DISTINCT
        oi.order_id,
        p.product_category_name_english AS category
    FROM workspace.olist_clean.order_items oi
    JOIN workspace.olist_clean.products p ON oi.product_id = p.product_id
    WHERE p.product_category_name_english != 'Uncategorized'
)
SELECT
    a.category AS category_a,
    b.category AS category_b,
    COUNT(*) AS pair_orders
FROM cats a
JOIN cats b ON a.order_id = b.order_id AND a.category < b.category
GROUP BY a.category, b.category
ORDER BY pair_orders DESC;