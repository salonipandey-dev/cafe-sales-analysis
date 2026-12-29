-- Run from the repository root: psql -X -v ON_ERROR_STOP=1 -d cafe_analysis -f tests/basket_mix.sql
\set ON_ERROR_STOP on
BEGIN;
\ir ../sql/sample_data.sql
\ir ../sql/category_revenue.sql
\ir ../sql/basket_mix.sql

DO $$
DECLARE
    b RECORD;
BEGIN
    IF (SELECT COUNT(*) FROM cafe_basket_mix) <> 2 THEN
        RAISE EXCEPTION 'Expected two basket groups';
    END IF;
    SELECT * INTO STRICT b FROM cafe_basket_mix WHERE basket_type = 'Single category';
    IF ROW(b.order_count, b.gross_revenue, b.revenue_share_pct)
       IS DISTINCT FROM ROW(3::BIGINT, 200::NUMERIC, 53.33::NUMERIC) THEN
        RAISE EXCEPTION 'Unexpected single-category metrics: %', b;
    END IF;
    SELECT * INTO STRICT b FROM cafe_basket_mix WHERE basket_type = 'Mixed category';
    IF ROW(b.order_count, b.gross_revenue, b.revenue_share_pct)
       IS DISTINCT FROM ROW(1::BIGINT, 175::NUMERIC, 46.67::NUMERIC) THEN
        RAISE EXCEPTION 'Unexpected mixed-category metrics: %', b;
    END IF;

    TRUNCATE pg_temp.cafe_sales;
    INSERT INTO pg_temp.cafe_sales VALUES
        ('free', 'A', 'completed', 1, 0),
        ('free', 'A', 'completed', 2, 0),
        ('free', 'B', 'cancelled', 1, 100);
    SELECT * INTO STRICT b FROM cafe_basket_mix;
    IF ROW(b.basket_type, b.order_count, b.gross_revenue)
       IS DISTINCT FROM ROW('Single category'::TEXT, 1::BIGINT, 0::NUMERIC)
       OR b.revenue_share_pct IS NOT NULL THEN
        RAISE EXCEPTION 'Unexpected all-free basket: %', b;
    END IF;

    TRUNCATE pg_temp.cafe_sales;
    IF EXISTS (SELECT 1 FROM cafe_basket_mix) THEN
        RAISE EXCEPTION 'Expected no baskets on empty input';
    END IF;
    RAISE NOTICE 'PASS: synthetic, repeated and excluded lines, free and empty baskets';
END;
$$;
ROLLBACK;
