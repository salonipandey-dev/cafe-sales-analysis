-- PostgreSQL starter checks. Adapt table and column names to the actual dataset.
-- Assumed staging table: cafe_sales(order_id, category, status, quantity, unit_price).
-- No dataset has been loaded or verified yet.

SELECT COUNT(*) AS row_count,
       COUNT(*) FILTER (WHERE order_id IS NULL OR BTRIM(order_id) = '') AS missing_order_id,
       COUNT(*) FILTER (WHERE category IS NULL OR BTRIM(category) = '') AS missing_category,
       COUNT(*) FILTER (WHERE status IS NULL OR BTRIM(status) = '') AS missing_status,
       COUNT(*) FILTER (
           WHERE quantity IS NULL OR quantity <= 0
              OR CAST(quantity AS TEXT) IN ('NaN', 'Infinity', '-Infinity')
       ) AS review_quantity,
       COUNT(*) FILTER (
           WHERE unit_price IS NULL OR unit_price < 0
              OR CAST(unit_price AS TEXT) IN ('NaN', 'Infinity', '-Infinity')
       ) AS review_price
FROM cafe_sales;

-- Inspect observed status labels before defining completed orders.
SELECT LOWER(BTRIM(status)) AS normalized_status, COUNT(*) AS row_count
FROM cafe_sales
GROUP BY 1
ORDER BY 2 DESC;

-- Repeated rows are candidates for review, not necessarily duplicates.
SELECT order_id, category, status, quantity, unit_price, COUNT(*) AS occurrences
FROM cafe_sales
GROUP BY order_id, category, status, quantity, unit_price
HAVING COUNT(*) > 1;
