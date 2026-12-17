-- Order value distribution (PostgreSQL 14+).
-- Run after sql/category_revenue.sql in the same psql session:
--   \i sql/order_value_distribution.sql
-- Uses only eligible lines, including zero-value orders. All amounts are
-- gross line values in the source currency, not net sales or profit.
-- Synthetic fixture: 4 orders, total 375, min 0, median 100, max 175,
-- average 93.75. An empty eligible input returns 0 orders, 0 gross
-- revenue and NULL for the distribution statistics.
--
-- Compute the median using exact NUMERIC arithmetic, rather than a
-- floating-point percentile. For even counts, average the middle two
-- order values; for odd counts, use the middle value.

CREATE OR REPLACE TEMP VIEW cafe_order_value_distribution AS
WITH order_totals AS (
    SELECT order_id, SUM(quantity * unit_price) AS order_value
    FROM cafe_sales_classified
    WHERE disposition = 'included'
    GROUP BY order_id
), ranked_orders AS (
    SELECT
        order_value,
        ROW_NUMBER() OVER (ORDER BY order_value, order_id) AS position,
        COUNT(*) OVER () AS order_count
    FROM order_totals
)
SELECT
    COUNT(*) AS included_orders,
    COALESCE(SUM(order_value), 0) AS gross_revenue,
    MIN(order_value) AS minimum_order_value,
    AVG(order_value) FILTER (
        WHERE position IN (
            order_count / 2 + order_count % 2,
            order_count / 2 + 1
        )
    ) AS median_order_value,
    MAX(order_value) AS maximum_order_value,
    ROUND(AVG(order_value), 2) AS average_order_value,
    COUNT(*) FILTER (WHERE order_value = 0) AS zero_value_orders
FROM ranked_orders;

SELECT * FROM cafe_order_value_distribution;
