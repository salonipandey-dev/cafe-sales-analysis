-- Run after sql/category_revenue.sql in the same session.
-- Each unordered pair is counted once per eligible order.
-- Confidence is directional; lift compares the pair with independent occurrence.
CREATE OR REPLACE TEMP VIEW cafe_category_pairs AS
WITH order_categories AS (
    SELECT DISTINCT order_id, category
    FROM cafe_sales_classified
    WHERE disposition = 'included'
), order_total AS (
    SELECT COUNT(DISTINCT order_id) AS n FROM order_categories
), category_totals AS (
    SELECT category, COUNT(*) AS category_orders
    FROM order_categories
    GROUP BY category
), pairs AS (
    SELECT a.category AS category_a, b.category AS category_b,
           COUNT(*) AS shared_orders
    FROM order_categories a
    JOIN order_categories b
      ON a.order_id = b.order_id AND a.category < b.category
    GROUP BY a.category, b.category
)
SELECT pairs.category_a, pairs.category_b, shared_orders,
       ROUND(100.0 * shared_orders / NULLIF(n, 0), 2) AS support_pct,
       a.category_orders AS category_a_orders,
       b.category_orders AS category_b_orders,
       ROUND(100.0 * shared_orders / NULLIF(a.category_orders, 0), 2)
           AS confidence_a_to_b_pct,
       ROUND(100.0 * shared_orders / NULLIF(b.category_orders, 0), 2)
           AS confidence_b_to_a_pct,
       ROUND(
           shared_orders::NUMERIC * n
           / NULLIF(a.category_orders::NUMERIC * b.category_orders, 0),
           4
       ) AS lift
FROM pairs
CROSS JOIN order_total
JOIN category_totals a ON a.category = pairs.category_a
JOIN category_totals b ON b.category = pairs.category_b;

SELECT * FROM cafe_category_pairs
ORDER BY shared_orders DESC, category_a, category_b;

