%sql
CREATE SCHEMA IF NOT EXISTS workspace.olist_analytics;

CREATE OR REPLACE TABLE workspace.olist_analytics.order_facts AS
SELECT
    o.order_id,
    c.customer_unique_id,
    c.customer_state,
    c.customer_city,
    o.order_purchase_timestamp,
    DATE_TRUNC('month', o.order_purchase_timestamp) AS order_month,
    o.delivery_days,
    o.delivery_delay_days,
    COUNT(oi.order_item_id) AS item_count,
    ROUND(SUM(oi.total_item_value), 2) AS order_total,
    MAX(p.payment_type) AS payment_type,
    MAX(p.payment_installments) AS installments,
    AVG(r.review_score) AS review_score
FROM workspace.olist_clean.orders o
JOIN workspace.olist_clean.customers c ON o.customer_id = c.customer_id
JOIN workspace.olist_clean.order_items oi ON o.order_id = oi.order_id
LEFT JOIN workspace.olist_clean.payments p ON o.order_id = p.order_id
LEFT JOIN workspace.olist_clean.reviews r ON o.order_id = r.order_id
GROUP BY
    o.order_id, c.customer_unique_id, c.customer_state, c.customer_city,
    o.order_purchase_timestamp, o.delivery_days, o.delivery_delay_days;

SELECT * FROM workspace.olist_analytics.order_facts LIMIT 10;
