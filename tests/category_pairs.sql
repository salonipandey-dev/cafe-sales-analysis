-- Run with psql -X -v ON_ERROR_STOP=1 -d cafe_analysis -f tests/category_pairs.sql
-- Fixtures and views are temporary, and the transaction is rolled back.
\set ON_ERROR_STOP on
BEGIN;
\ir ../sql/sample_data.sql
\ir ../sql/category_revenue.sql
\ir ../sql/category_pairs.sql

DO $$
DECLARE
    pair RECORD;
BEGIN
    SELECT * INTO STRICT pair FROM cafe_category_pairs;
    IF ROW(pair.category_a, pair.category_b, pair.shared_orders,
           pair.support_pct, pair.category_a_orders, pair.category_b_orders,
           pair.confidence_a_to_b_pct, pair.confidence_b_to_a_pct, pair.lift)
       IS DISTINCT FROM
       ROW('Bakery'::TEXT, 'Coffee'::TEXT, 1::BIGINT,
           25::NUMERIC, 2::BIGINT, 2::BIGINT,
           50::NUMERIC, 50::NUMERIC, 1::NUMERIC) THEN
        RAISE EXCEPTION 'Synthetic category pair metrics failed: %', pair;
    END IF;
    RAISE NOTICE 'PASS: synthetic support, directional confidence and lift';

    TRUNCATE pg_temp.cafe_sales;
    INSERT INTO pg_temp.cafe_sales VALUES
        ('o1',   'A',   'completed',   1, 10),
        (' o1 ', ' A ', ' COMPLETED ', 1, 10),
        ('o1',   'B',   'completed',   1, 10),
        ('o1',   'B',   'completed',   1, 10),
        ('o2',   'A',   'completed',   1, 10),
        ('o2',   'B',   'completed',   1, 10),
        ('o2',   'C',   'completed',   1, 10),
        ('o3',   'A',   'completed',   1, 10),
        ('o4',   'C',   'completed',   1,  0),
        ('o1',   'C',   'cancelled',   1, 10),
        ('o5',   'B',   'cancelled',   1, 10),
        ('o6',   'C',   'completed',   0, 10),
        (NULL,   'B',   'completed',   1, 10),
        ('o7',   ' ',   'completed',   1, 10);

    IF EXISTS (
        WITH expected (
            category_a, category_b, shared_orders, support_pct,
            category_a_orders, category_b_orders,
            confidence_a_to_b_pct, confidence_b_to_a_pct, lift
        ) AS (
            VALUES
                ('A', 'B', 2::BIGINT, 50::NUMERIC, 3::BIGINT, 2::BIGINT,
                 66.67::NUMERIC, 100::NUMERIC, 1.3333::NUMERIC),
                ('A', 'C', 1, 25, 3, 2, 33.33, 50, 0.6667),
                ('B', 'C', 1, 25, 2, 2, 50, 50, 1)
        )
        SELECT 1
        FROM expected e
        FULL JOIN cafe_category_pairs p USING (category_a, category_b)
        WHERE e.category_a IS NULL OR p.category_a IS NULL
           OR ROW(p.shared_orders, p.support_pct,
                  p.category_a_orders, p.category_b_orders,
                  p.confidence_a_to_b_pct, p.confidence_b_to_a_pct, p.lift)
              IS DISTINCT FROM
              ROW(e.shared_orders, e.support_pct,
                  e.category_a_orders, e.category_b_orders,
                  e.confidence_a_to_b_pct, e.confidence_b_to_a_pct, e.lift)
    ) THEN
        RAISE EXCEPTION 'Asymmetric, repeated-line or multi-category metrics failed';
    END IF;
    RAISE NOTICE 'PASS: asymmetric confidence, three-category baskets, normalization and exclusions';

    TRUNCATE pg_temp.cafe_sales;
    INSERT INTO pg_temp.cafe_sales VALUES
        ('free', 'A', 'completed', 1, 0),
        ('free', 'B', 'completed', 1, 0);
    SELECT * INTO STRICT pair FROM cafe_category_pairs;
    IF ROW(pair.shared_orders, pair.support_pct,
           pair.category_a_orders, pair.category_b_orders,
           pair.confidence_a_to_b_pct, pair.confidence_b_to_a_pct, pair.lift)
       IS DISTINCT FROM
       ROW(1::BIGINT, 100::NUMERIC, 1::BIGINT, 1::BIGINT,
           100::NUMERIC, 100::NUMERIC, 1::NUMERIC) THEN
        RAISE EXCEPTION 'All-free baskets must count as eligible orders: %', pair;
    END IF;
    RAISE NOTICE 'PASS: all-free baskets use order counts rather than revenue';

    TRUNCATE pg_temp.cafe_sales;
    INSERT INTO pg_temp.cafe_sales VALUES
        ('single-1', 'A', 'completed', 1, 10),
        ('single-1', 'A', 'completed', 2, 10),
        ('single-2', 'B', 'completed', 1, 10);
    IF EXISTS (SELECT 1 FROM cafe_category_pairs) THEN
        RAISE EXCEPTION 'Single-category baskets must not generate category pairs';
    END IF;
    RAISE NOTICE 'PASS: single-category baskets return no pairs';

    TRUNCATE pg_temp.cafe_sales;
    INSERT INTO pg_temp.cafe_sales VALUES
        ('excluded', 'A', 'cancelled', 1, 10),
        ('excluded', 'B', 'cancelled', 1, 10);
    IF EXISTS (SELECT 1 FROM cafe_category_pairs) THEN
        RAISE EXCEPTION 'All-excluded input must return no pairs';
    END IF;
    RAISE NOTICE 'PASS: all-excluded input returns no pairs';

    TRUNCATE pg_temp.cafe_sales;
    IF EXISTS (SELECT 1 FROM cafe_category_pairs) THEN
        RAISE EXCEPTION 'Empty input must return no pairs';
    END IF;
    RAISE NOTICE 'PASS: empty input returns no pairs without division errors';
END;
$$;

ROLLBACK;
