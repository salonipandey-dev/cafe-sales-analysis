-- Run after sql/category_revenue.sql in the same session.
-- Group eligible lines by the normalized order ID across all categories.
WITH order_totals AS (
    SELECT order_id, SUM(quantity * unit_price) AS order_value
    FROM cafe_sales_classified
    WHERE disposition = 'included'
    GROUP BY order_id
)
SELECT
    COUNT(*) AS included_orders,
    COALESCE(SUM(order_value), 0) AS gross_revenue,
    ROUND(AVG(order_value), 2) AS average_order_value
FROM order_totals;
