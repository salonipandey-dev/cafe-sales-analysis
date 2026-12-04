-- SYNTHETIC demonstration rows, not observed cafe transactions.
-- The temporary table shadows any persistent cafe_sales table in this session.
-- Use a fresh connection; do not replace real staging data with this fixture.
CREATE TEMP TABLE cafe_sales (
    order_id TEXT,
    category TEXT,
    status TEXT,
    quantity NUMERIC,
    unit_price NUMERIC
);

INSERT INTO cafe_sales (order_id, category, status, quantity, unit_price) VALUES
    ('1001',   'Coffee',   'completed',    2,    50),
    (' 1001 ', ' Coffee ', ' COMPLETED ',  1,    50),
    ('1002',   'Tea',      'completed',    3,    50),
    ('1003',   'Bakery',   'completed',    2,    25),
    ('1004',   'Coffee',   'completed',    1,     0),
    ('1001',   'Bakery',   'completed',    1,    25),
    ('1005',   'Coffee',   'cancelled',    3,    50),
    ('1006',   'Coffee',   NULL,           1,    50),
    ('1007',   'Coffee',   'processing',   1,    50),
    (NULL,     'Tea',      'completed',    1,    50),
    ('1008',   '  ',       'completed',    1,    50),
    ('1009',   'Tea',      'completed',    0,    50),
    ('1010',   'Tea',      'completed',    1,   -50),
    ('1011',   'Tea',      'completed', NULL,    50),
    ('1012',   'Tea',      'completed',    1,  NULL);
