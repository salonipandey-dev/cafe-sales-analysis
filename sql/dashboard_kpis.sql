-- Run category_revenue.sql first in the same PostgreSQL session.
-- Gross revenue is not net revenue or profit.
CREATE OR REPLACE TEMP VIEW cafe_dashboard_kpis AS
WITH totals AS (
    SELECT COUNT(*) AS eligible_lines,
           COUNT(DISTINCT order_id) AS eligible_orders,
           COUNT(DISTINCT category) AS active_categories,
           COALESCE(SUM(quantity), 0) AS units_sold,
           COALESCE(SUM(quantity * unit_price), 0) AS gross_revenue
    FROM cafe_sales_classified
    WHERE disposition = 'included'
)
SELECT totals.*,
       gross_revenue / NULLIF(eligible_orders, 0) AS average_order_value,
       units_sold / NULLIF(eligible_orders, 0) AS units_per_order,
       gross_revenue / NULLIF(units_sold, 0) AS revenue_per_unit
FROM totals;

SELECT * FROM cafe_dashboard_kpis;
