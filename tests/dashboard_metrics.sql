-- Run: psql -X -v ON_ERROR_STOP=1 -d cafe_analysis -f tests/dashboard_metrics.sql
-- All fixtures and views are temporary; the transaction is rolled back.
\set ON_ERROR_STOP on
BEGIN;
\ir ../sql/sample_data.sql
\ir ../sql/category_revenue.sql
\ir ../sql/dashboard_kpis.sql
\ir ../sql/order_value_distribution.sql

DO $$
DECLARE
    k RECORD;
    d RECORD;
BEGIN
    SELECT * INTO STRICT k FROM cafe_dashboard_kpis;
    SELECT * INTO STRICT d FROM cafe_order_value_distribution;
    IF ROW(k.eligible_lines, k.eligible_orders, k.active_categories,
           k.units_sold, k.gross_revenue, k.average_order_value,
           k.units_per_order, k.revenue_per_unit)
       IS DISTINCT FROM
       ROW(6::BIGINT, 4::BIGINT, 3::BIGINT, 10::NUMERIC,
           375::NUMERIC, 93.75::NUMERIC, 2.5::NUMERIC, 37.5::NUMERIC)
       OR ROW(d.included_orders, d.gross_revenue, d.minimum_order_value,
              d.median_order_value, d.maximum_order_value,
              d.average_order_value, d.zero_value_orders)
          IS DISTINCT FROM
          ROW(4::BIGINT, 375::NUMERIC, 0::NUMERIC, 100::NUMERIC,
              175::NUMERIC, 93.75::NUMERIC, 1::BIGINT) THEN
        RAISE EXCEPTION 'Unexpected synthetic KPI or distribution: %, %', k, d;
    END IF;
    RAISE NOTICE 'PASS: synthetic KPI totals and even-count median';

    TRUNCATE pg_temp.cafe_sales;
    INSERT INTO pg_temp.cafe_sales VALUES
        ('o1', 'A', 'completed', 1, 5),
        (' o1 ', ' B ', ' COMPLETED ', 2, 5),
        ('o2', 'B', 'completed', 2, 0),
        ('o3', 'A', 'completed', 3, 10),
        ('o3', 'C', 'cancelled', 1, 999);
    SELECT * INTO STRICT k FROM cafe_dashboard_kpis;
    SELECT * INTO STRICT d FROM cafe_order_value_distribution;
    IF ROW(k.eligible_lines, k.eligible_orders, k.active_categories,
           k.units_sold, k.gross_revenue, k.average_order_value,
           k.revenue_per_unit)
       IS DISTINCT FROM
       ROW(4::BIGINT, 3::BIGINT, 2::BIGINT, 8::NUMERIC,
           45::NUMERIC, 15::NUMERIC, 5.625::NUMERIC)
       OR ROUND(k.units_per_order, 4) IS DISTINCT FROM 2.6667::NUMERIC
       OR ROW(d.included_orders, d.gross_revenue, d.minimum_order_value,
              d.median_order_value, d.maximum_order_value,
              d.average_order_value, d.zero_value_orders)
          IS DISTINCT FROM
          ROW(3::BIGINT, 45::NUMERIC, 0::NUMERIC, 15::NUMERIC,
              30::NUMERIC, 15::NUMERIC, 1::BIGINT) THEN
        RAISE EXCEPTION 'Unexpected odd-count or multi-line order metrics: %, %', k, d;
    END IF;
    RAISE NOTICE 'PASS: odd-count median, normalized order IDs and excluded lines';

    TRUNCATE pg_temp.cafe_sales;
    INSERT INTO pg_temp.cafe_sales VALUES
        ('free', 'A', 'completed', 1, 0),
        ('free', 'B', 'completed', 2, 0);
    SELECT * INTO STRICT k FROM cafe_dashboard_kpis;
    SELECT * INTO STRICT d FROM cafe_order_value_distribution;
    IF ROW(k.eligible_lines, k.eligible_orders, k.active_categories,
           k.units_sold, k.gross_revenue, k.average_order_value,
           k.units_per_order, k.revenue_per_unit)
       IS DISTINCT FROM
       ROW(2::BIGINT, 1::BIGINT, 2::BIGINT, 3::NUMERIC,
           0::NUMERIC, 0::NUMERIC, 3::NUMERIC, 0::NUMERIC)
       OR ROW(d.included_orders, d.gross_revenue, d.minimum_order_value,
              d.median_order_value, d.maximum_order_value,
              d.average_order_value, d.zero_value_orders)
          IS DISTINCT FROM
          ROW(1::BIGINT, 0::NUMERIC, 0::NUMERIC, 0::NUMERIC,
              0::NUMERIC, 0::NUMERIC, 1::BIGINT) THEN
        RAISE EXCEPTION 'Unexpected all-free order metrics: %, %', k, d;
    END IF;
    RAISE NOTICE 'PASS: single free order remains eligible';

    TRUNCATE pg_temp.cafe_sales;
    INSERT INTO pg_temp.cafe_sales VALUES
        ('excluded', 'A', 'cancelled', 1, 10);
    FOR scenario IN 1..2 LOOP
        SELECT * INTO STRICT k FROM cafe_dashboard_kpis;
        SELECT * INTO STRICT d FROM cafe_order_value_distribution;
        IF ROW(k.eligible_lines, k.eligible_orders, k.active_categories,
               k.units_sold, k.gross_revenue)
           IS DISTINCT FROM
           ROW(0::BIGINT, 0::BIGINT, 0::BIGINT, 0::NUMERIC, 0::NUMERIC)
           OR k.average_order_value IS NOT NULL
           OR k.units_per_order IS NOT NULL
           OR k.revenue_per_unit IS NOT NULL
           OR ROW(d.included_orders, d.gross_revenue, d.zero_value_orders)
              IS DISTINCT FROM ROW(0::BIGINT, 0::NUMERIC, 0::BIGINT)
           OR d.minimum_order_value IS NOT NULL
           OR d.median_order_value IS NOT NULL
           OR d.maximum_order_value IS NOT NULL
           OR d.average_order_value IS NOT NULL THEN
            RAISE EXCEPTION 'Unexpected all-excluded or empty metrics: %, %', k, d;
        END IF;
        TRUNCATE pg_temp.cafe_sales;
    END LOOP;
    RAISE NOTICE 'PASS: all-excluded and empty inputs safely return NULL ratios';
END;
$$;

ROLLBACK;
