-- Run after sql/category_revenue.sql in the same session.
-- Each unordered pair is counted once per eligible order.
WITH order_categories AS (
    SELECT DISTINCT order_id, category
    FROM cafe_sales_classified
    WHERE disposition = 'included'
), order_total AS (
    SELECT COUNT(DISTINCT order_id) AS n FROM order_categories
), pairs AS (
    SELECT a.category AS category_a, b.category AS category_b,
           COUNT(*) AS shared_orders
    FROM order_categories a
    JOIN order_categories b
      ON a.order_id = b.order_id AND a.category < b.category
    GROUP BY a.category, b.category
)
SELECT category_a, category_b, shared_orders,
       ROUND(100.0 * shared_orders / NULLIF(n, 0), 2) AS support_pct
FROM pairs CROSS JOIN order_total
ORDER BY shared_orders DESC, category_a, category_b;
