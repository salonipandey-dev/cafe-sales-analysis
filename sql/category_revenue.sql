-- PostgreSQL analysis for a typed cafe_sales staging table.
-- Required columns: order_id TEXT, category TEXT, status TEXT,
--                   quantity NUMERIC, unit_price NUMERIC.
-- One row represents an order line; repeated order IDs are allowed.
-- Verify the source status mapping before using 'completed' with real data.
-- Revenue here is quantity * unit_price; discounts, refunds and tax are not
-- adjusted separately. Category names are trimmed but remain case-sensitive.
-- Temporary views affect only the current database session.

CREATE OR REPLACE TEMP VIEW cafe_sales_classified AS
SELECT
    BTRIM(order_id) AS order_id,
    BTRIM(category) AS category,
    quantity::NUMERIC AS quantity,
    unit_price::NUMERIC AS unit_price,
    -- First matching reason wins so excluded rows are counted only once.
    CASE
        WHEN LOWER(BTRIM(status)) IS DISTINCT FROM 'completed'
            THEN 'not_completed'
        WHEN order_id IS NULL OR BTRIM(order_id) = ''
            THEN 'missing_order_id'
        WHEN category IS NULL OR BTRIM(category) = ''
            THEN 'missing_category'
        WHEN quantity IS NULL OR quantity <= 0
             OR quantity::TEXT IN ('NaN', 'Infinity', '-Infinity')
            THEN 'invalid_quantity'
        WHEN unit_price IS NULL OR unit_price < 0
             OR unit_price::TEXT IN ('NaN', 'Infinity', '-Infinity')
            THEN 'invalid_unit_price'
        ELSE 'included'
    END AS disposition
FROM cafe_sales;

CREATE OR REPLACE TEMP VIEW cafe_category_revenue AS
WITH category_totals AS (
    SELECT
        category,
        COUNT(*) AS line_count,
        COUNT(DISTINCT order_id) AS completed_orders,
        SUM(quantity) AS units_sold,
        SUM(quantity * unit_price) AS gross_revenue
    FROM cafe_sales_classified
    WHERE disposition = 'included'
    GROUP BY category
)
SELECT
    DENSE_RANK() OVER (ORDER BY gross_revenue DESC) AS revenue_rank,
    category,
    line_count,
    completed_orders,
    units_sold,
    gross_revenue,
    ROUND(
        100 * gross_revenue / NULLIF(SUM(gross_revenue) OVER (), 0),
        2
    ) AS revenue_share_pct
FROM category_totals;

CREATE OR REPLACE TEMP VIEW cafe_sales_audit AS
WITH line_totals AS (
    SELECT
        COUNT(*) AS input_rows,
        COUNT(*) FILTER (WHERE disposition = 'included') AS included_rows,
        COUNT(*) FILTER (WHERE disposition <> 'included') AS excluded_rows,
        COUNT(*) FILTER (WHERE disposition = 'not_completed') AS not_completed_rows,
        COUNT(*) FILTER (WHERE disposition = 'missing_order_id') AS missing_order_id_rows,
        COUNT(*) FILTER (WHERE disposition = 'missing_category') AS missing_category_rows,
        COUNT(*) FILTER (WHERE disposition = 'invalid_quantity') AS invalid_quantity_rows,
        COUNT(*) FILTER (WHERE disposition = 'invalid_unit_price') AS invalid_unit_price_rows,
        COALESCE(
            SUM(quantity * unit_price) FILTER (WHERE disposition = 'included'),
            0
        ) AS included_revenue
    FROM cafe_sales_classified
), category_totals AS (
    SELECT COALESCE(SUM(gross_revenue), 0) AS category_revenue
    FROM cafe_category_revenue
)
SELECT
    line_totals.*,
    category_totals.category_revenue,
    line_totals.included_revenue - category_totals.category_revenue
        AS reconciliation_difference
FROM line_totals CROSS JOIN category_totals;

-- All categories are returned; rank 1 retains every category tied for first.
SELECT * FROM cafe_category_revenue ORDER BY revenue_rank, category;

-- A single audit row is returned even when the source is empty.
SELECT * FROM cafe_sales_audit;
