-- Run from the repository root with psql, after creating exports/.
-- Use a fresh connection; optionally load sql/sample_data.sql first.
-- Without the sample loader, cafe_sales must already satisfy the input contract.
-- A consistent database snapshot is used for all six reporting outputs.
\set ON_ERROR_STOP on
BEGIN ISOLATION LEVEL REPEATABLE READ;
\ir category_revenue.sql
\ir dashboard_kpis.sql
\ir order_value_distribution.sql
\ir basket_mix.sql
\ir category_pairs.sql

-- \copy writes to the psql client's filesystem, not the database server.
\copy (SELECT * FROM cafe_dashboard_kpis) TO 'exports/dashboard_kpis.csv' WITH (FORMAT CSV, HEADER true)
\copy (SELECT * FROM cafe_category_revenue ORDER BY revenue_rank, category) TO 'exports/category_revenue.csv' WITH (FORMAT CSV, HEADER true)
\copy (SELECT * FROM cafe_order_value_distribution) TO 'exports/order_value_distribution.csv' WITH (FORMAT CSV, HEADER true)
\copy (SELECT * FROM cafe_basket_mix ORDER BY order_count DESC, basket_type) TO 'exports/basket_mix.csv' WITH (FORMAT CSV, HEADER true)
\copy (SELECT * FROM cafe_category_pairs ORDER BY shared_orders DESC, category_a, category_b) TO 'exports/category_pairs.csv' WITH (FORMAT CSV, HEADER true)
\copy (SELECT * FROM cafe_sales_audit) TO 'exports/sales_audit.csv' WITH (FORMAT CSV, HEADER true)
COMMIT;
