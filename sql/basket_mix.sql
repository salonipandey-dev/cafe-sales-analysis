-- Run after sql/category_revenue.sql in the same session.
-- Each order belongs to one group, based only on its eligible lines.
CREATE OR REPLACE TEMP VIEW cafe_basket_mix AS
WITH orders AS (
    SELECT
        order_id,
        COUNT(DISTINCT category) AS category_count,
        SUM(quantity * unit_price) AS order_value
    FROM cafe_sales_classified
    WHERE disposition = 'included'
    GROUP BY order_id
), basket_totals AS (
    SELECT
        CASE WHEN category_count = 1 THEN 'Single category'
             ELSE 'Mixed category' END AS basket_type,
        COUNT(*) AS order_count,
        SUM(order_value) AS gross_revenue
    FROM orders
    GROUP BY 1
)
SELECT
    basket_type,
    order_count,
    gross_revenue,
    ROUND(100.0 * gross_revenue / NULLIF(SUM(gross_revenue) OVER (), 0), 2)
        AS revenue_share_pct
FROM basket_totals;

SELECT * FROM cafe_basket_mix ORDER BY order_count DESC, basket_type;
