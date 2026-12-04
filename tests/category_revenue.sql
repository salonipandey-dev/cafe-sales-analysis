-- Run with psql -X -v ON_ERROR_STOP=1 -d cafe_analysis -f tests/category_revenue.sql
-- Fixtures and views are temporary, and the transaction is rolled back.
\set ON_ERROR_STOP on
BEGIN;
\ir ../sql/sample_data.sql
\ir ../sql/category_revenue.sql

DO $$
DECLARE
    audit RECORD;
BEGIN
    SELECT * INTO STRICT audit FROM cafe_sales_audit;
    IF audit.input_rows <> 15 OR audit.included_rows <> 6
       OR audit.excluded_rows <> 9 OR audit.not_completed_rows <> 3
       OR audit.missing_order_id_rows <> 1 OR audit.missing_category_rows <> 1
       OR audit.invalid_quantity_rows <> 2 OR audit.invalid_unit_price_rows <> 2
       OR audit.included_revenue <> 375 OR audit.category_revenue <> 375
       OR audit.reconciliation_difference <> 0 THEN
        RAISE EXCEPTION 'Synthetic fixture audit failed: %', audit;
    END IF;
    IF (SELECT COUNT(*) FROM cafe_category_revenue) <> 3
       OR (SELECT COUNT(*) FROM cafe_category_revenue
           WHERE revenue_rank = 1 AND gross_revenue = 150
                 AND revenue_share_pct = 40 AND category IN ('Coffee', 'Tea')) <> 2
       OR NOT EXISTS (SELECT 1 FROM cafe_category_revenue
           WHERE category = 'Bakery' AND revenue_rank = 2
                 AND gross_revenue = 75 AND revenue_share_pct = 20)
       OR NOT EXISTS (SELECT 1 FROM cafe_category_revenue
           WHERE category = 'Coffee' AND line_count = 3
                 AND completed_orders = 2 AND units_sold = 4) THEN
        RAISE EXCEPTION 'Category totals, tied ranks or order counts failed';
    END IF;
    RAISE NOTICE 'PASS: normalization, tied ranks, free items, exclusions and reconciliation';

    TRUNCATE pg_temp.cafe_sales;
    INSERT INTO pg_temp.cafe_sales VALUES
        ('free-1', 'Coffee', 'completed', 1, 0),
        ('free-2', 'Tea', 'completed', 2, 0);
    IF (SELECT COUNT(*) FROM cafe_category_revenue) <> 2
       OR EXISTS (SELECT 1 FROM cafe_category_revenue
           WHERE revenue_share_pct IS NOT NULL OR revenue_rank <> 1)
       OR (SELECT category_revenue FROM cafe_sales_audit) <> 0 THEN
        RAISE EXCEPTION 'Zero revenue must produce NULL percentages and tied ranks';
    END IF;
    RAISE NOTICE 'PASS: all-free orders avoid division by zero';

    TRUNCATE pg_temp.cafe_sales;
    INSERT INTO pg_temp.cafe_sales VALUES
        ('cancelled', 'Coffee', 'cancelled', NULL, NULL);
    SELECT * INTO STRICT audit FROM cafe_sales_audit;
    IF EXISTS (SELECT 1 FROM cafe_category_revenue)
       OR audit.input_rows <> 1 OR audit.included_rows <> 0
       OR audit.excluded_rows <> 1 OR audit.not_completed_rows <> 1
       OR audit.invalid_quantity_rows <> 0 OR audit.invalid_unit_price_rows <> 0
       OR audit.category_revenue <> 0 OR audit.reconciliation_difference <> 0 THEN
        RAISE EXCEPTION 'All-excluded rows or first-reason accounting failed';
    END IF;
    RAISE NOTICE 'PASS: an excluded row with multiple issues is counted once';

    TRUNCATE pg_temp.cafe_sales;
    SELECT * INTO STRICT audit FROM cafe_sales_audit;
    IF EXISTS (SELECT 1 FROM cafe_category_revenue)
       OR audit.input_rows <> 0 OR audit.included_rows <> 0
       OR audit.excluded_rows <> 0 OR audit.included_revenue <> 0
       OR audit.category_revenue <> 0 OR audit.reconciliation_difference <> 0 THEN
        RAISE EXCEPTION 'Empty input audit failed';
    END IF;
    RAISE NOTICE 'PASS: empty input returns a zeroed audit';

    TRUNCATE pg_temp.cafe_sales;
    INSERT INTO pg_temp.cafe_sales VALUES
        ('decimal', 'Coffee', 'completed', 0.1, 0.2),
        ('nan-q', 'Coffee', 'completed', 'NaN', 1),
        ('inf-q', 'Coffee', 'completed', 'Infinity', 1),
        ('neg-inf-q', 'Coffee', 'completed', '-Infinity', 1),
        ('nan-p', 'Coffee', 'completed', 1, 'NaN'),
        ('inf-p', 'Coffee', 'completed', 1, 'Infinity'),
        ('neg-inf-p', 'Coffee', 'completed', 1, '-Infinity'),
        ('negative-q', 'Coffee', 'completed', -1, 1),
        (' ', 'Coffee', 'completed', 1, 1);
    SELECT * INTO STRICT audit FROM cafe_sales_audit;
    IF audit.input_rows <> 9 OR audit.included_rows <> 1
       OR audit.excluded_rows <> 8 OR audit.invalid_quantity_rows <> 4
       OR audit.invalid_unit_price_rows <> 3 OR audit.missing_order_id_rows <> 1
       OR audit.included_revenue <> 0.02 OR audit.category_revenue <> 0.02
       OR audit.reconciliation_difference <> 0 THEN
        RAISE EXCEPTION 'Decimal precision or invalid numeric handling failed: %', audit;
    END IF;
    RAISE NOTICE 'PASS: exact decimal revenue and non-finite value exclusions';
END;
$$;

ROLLBACK;
