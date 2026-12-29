# Café Sales Analysis

**Which café product category earns the most revenue from completed orders?**

This PostgreSQL project ranks categories by line revenue and reports which rows
were excluded. It is in progress: no real dataset, source license, currency or
business findings have been validated. The included sample is synthetic.

## Run the demonstration

Use PostgreSQL 14 or newer with the psql command-line client. Create a development
database once, then run the eight scripts in the same connection:

```sh
createdb cafe_analysis
psql -X -v ON_ERROR_STOP=1 -d cafe_analysis \
  -f sql/sample_data.sql \
  -f sql/data_quality.sql \
  -f sql/category_revenue.sql \
  -f sql/order_value.sql \
  -f sql/order_value_distribution.sql \
  -f sql/dashboard_kpis.sql \
  -f sql/basket_mix.sql \
  -f sql/category_pairs.sql
```

The sample creates a temporary table. Its data and the analysis views disappear
when the connection closes. Run the demonstration in a fresh connection.

Expected **synthetic** category results (amounts have no assigned currency):

| Rank | Category | Revenue | Share |
| --- | --- | --- | --- |
| 1 | Coffee | 150 | 40% |
| 1 | Tea | 150 | 40% |
| 2 | Bakery | 75 | 20% |

The audit reports 15 input rows, 6 included rows, 9 excluded rows and total revenue
of 375. Its reconciliation difference should be zero. These fixture values are
examples, not evidence about a real café.

### Average order value in the synthetic sample

The six included lines belong to four orders. Order `1001` has two Coffee lines
and one Bakery line, which together contribute 175. The other order values are
150, 50 and 0. The average order value is therefore **375 / 4 = 93.75**.

The [order value query](sql/order_value.sql) counts each order ID once across
categories. An order with at least one eligible line counts, and only its eligible
lines contribute to its value. A free order counts in the average. With no
eligible orders, the query returns zero orders, zero revenue and a `NULL` average.

### Dashboard KPIs and order value distribution

The [dashboard KPI view](sql/dashboard_kpis.sql) returns a single row of metrics
from eligible order lines. The [order value distribution](sql/order_value_distribution.sql)
adds the minimum, median, maximum and number of zero-value orders. Both scripts
run after category revenue in the same session.

| Synthetic metric | Expected value |
| --- | ---: |
| Eligible order lines | 6 |
| Distinct orders | 4 |
| Active categories | 3 |
| Units sold | 10 |
| Gross revenue | 375 |
| Average order value | 93.75 |
| Units per order | 2.5 |
| Revenue per unit | 37.5 |
| Median order value | 100 |
| Minimum / maximum order value | 0 / 175 |
| Zero-value orders | 1 |

The median is the average of the two middle order values (50 and 150);
for an odd order count it is the middle value. With no eligible orders,
counts and gross revenue are zero while ratios and distribution statistics
are `NULL`. A free eligible order is included in counts and distribution.

### Basket mix

How much revenue comes from orders spanning multiple categories? The
[basket mix query](sql/basket_mix.sql) groups eligible lines by order ID before
counting distinct categories. Repeated lines from one category still form a
single-category order.

| Basket type | Orders | Gross revenue | Revenue share |
| --- | ---: | ---: | ---: |
| Single category | 3 | 200 | 53.33% |
| Mixed category | 1 | 175 | 46.67% |

In the synthetic sample, order `1001` combines Coffee and Bakery. It accounts
for one of four orders and 46.67% of gross revenue. Both groups together account
for all four orders and all 375 units of revenue. The free Coffee order counts
in the single-category group. A group appears only when it contains an eligible
order. If total revenue is zero, revenue shares are `NULL`.

### Category co-occurrence

The [category pairs query](sql/category_pairs.sql) counts each unordered category
pair once per eligible order. Support is the percentage of all eligible orders
containing both categories, including single-category orders in the denominator.
Repeated lines do not inflate pair counts.

The query also reports each category's order count, directional confidence and
lift. For a pair A and B, let N be all eligible orders, nA and nB the orders with
each category, and nAB the orders containing both:

| Metric | Formula | Meaning |
| --- | --- | --- |
| Support | `100 * nAB / N` | Percentage of all eligible orders containing both |
| Confidence A → B | `100 * nAB / nA` | Percentage of A orders that also contain B |
| Confidence B → A | `100 * nAB / nB` | Percentage of B orders that also contain A |
| Lift | `nAB * N / (nA * nB)` | Observed pairing relative to independent occurrence |

Confidence can differ by direction. Lift above 1 means the categories occur
together more often than expected under independence, 1 matches that baseline,
and below 1 means less often. Percentages are rounded to two decimals; lift is
rounded to four decimals and calculated from the unrounded counts. These metrics
describe association and do not establish that promoting a pair will cause sales.

In the synthetic sample, Bakery and Coffee each appear in two of four orders and
share one order. Support is 25%, confidence is 50% in both directions, and lift
is 1.0000. This is a demonstration, not a validated recommendation for a real
café. Free orders count in these order-based metrics. An input without
mixed-category orders returns no pairs.

Results are available in the temporary `cafe_category_pairs` view for follow-up
queries in the same connection. The displayed result sorts by shared orders,
then category names.

## Input contract and metric rules

Map a verified dataset into a table named `cafe_sales` before running the analysis
against real data. Do not run the sample loader in that connection.

| Column | PostgreSQL type | Meaning |
| --- | --- | --- |
| `order_id` | `TEXT` | Order identifier; may appear on several lines |
| `category` | `TEXT` | Product category for this line |
| `status` | `TEXT` | Source order status mapped to the verified vocabulary |
| `quantity` | `NUMERIC` | Units on this line |
| `unit_price` | `NUMERIC` | Price per unit, in one consistent currency |

- Each row is an order line. No rows are automatically deduplicated; review
  repeated rows using the quality checks and the source's line identifiers.
- Status is trimmed and lowercased; only `completed` is included. Confirm or adapt
  that status mapping using the source documentation before drawing conclusions.
- Included rows need nonblank order IDs and categories, positive finite quantities,
  and nonnegative finite prices. Zero-price items are allowed. Numeric parsing and
  source-specific validation must happen before loading this typed table.
- Revenue is the exact numeric sum of `quantity * unit_price`. It is a gross
  line-value proxy, not profit or verified net revenue. Discount, refund and tax
  treatment must be established from the dataset.
- Category labels are trimmed and remain case-sensitive. Review aliases before
  loading data; `Coffee` and `coffee` otherwise form different categories.
- `DENSE_RANK` keeps tied categories together. Revenue share is rounded to two
  decimals and is `NULL` when total revenue is zero.
- `completed_orders` counts distinct included order IDs within each category.
  An order can span categories, so these counts must not be summed as total orders.
- The audit assigns each excluded row its first matching reason: status, order ID,
  category, quantity, then price. It reports a zeroed audit for an empty input.

## Export dashboard data for Power BI

From the repository root, run the following with psql (create `exports/` first if using a shell other than Bash):

```sh
mkdir -p exports
psql -X -v ON_ERROR_STOP=1 -d cafe_analysis -f sql/sample_data.sql -f sql/export_dashboard.sql
```

This exports six aggregate CSVs (KPI, category revenue, order distribution,
basket mix, category pairs and audit) using a single database snapshot. To use
validated real data, omit `sql/sample_data.sql` and connect to its staging
database. The exports are ignored by Git. See the [dashboard design](docs/dashboard-design.md)
for import types, percentage formatting and reconciliation guidance. No PBIX
file or validated real-data dashboard is included.

## Validate the SQL

```sh
psql -X -v ON_ERROR_STOP=1 -d cafe_analysis -f tests/category_revenue.sql
psql -X -v ON_ERROR_STOP=1 -d cafe_analysis -f tests/category_pairs.sql
psql -X -v ON_ERROR_STOP=1 -d cafe_analysis -f tests/dashboard_metrics.sql
psql -X -v ON_ERROR_STOP=1 -d cafe_analysis -f tests/basket_mix.sql
```

Each regression script uses temporary fixtures inside a rolled-back transaction.
The revenue checks cover normalization, tied ranks, order counts, excluded rows,
reconciliation, all-free orders, empty input, decimal precision and non-finite
numeric values. The pair checks cover the synthetic example, asymmetric
confidence, lift above and below 1, repeated lines, multi-category baskets,
normalization, excluded rows, free orders and inputs with no pairs. The dashboard metrics checks cover the
synthetic fixture, even and odd medians, normalized multi-line order IDs,
excluded lines, free orders and empty input. The basket mix checks cover the
synthetic totals, repeated categories, excluded lines, free orders and empty input.

## Project files and next step

- [Analysis plan](docs/analysis-plan.md): methodology and dataset requirements.
- [Dataset validation checklist](docs/dataset-validation.md): source and reconciliation checks.
- [Power BI dashboard design](docs/dashboard-design.md): report layout and validation.
- [CSV export](sql/export_dashboard.sql): aggregate reporting data for Power BI.
- [Dashboard KPIs](sql/dashboard_kpis.sql) and [order distribution](sql/order_value_distribution.sql).
- [Dashboard metric checks](tests/dashboard_metrics.sql).
- [Quality checks](sql/data_quality.sql): missing values, statuses and repeated rows.
- [Revenue analysis](sql/category_revenue.sql): category rankings and an exclusion audit.
- [Category pairs](sql/category_pairs.sql): support, confidence and lift.
- [Synthetic data](sql/sample_data.sql), [revenue checks](tests/category_revenue.sql)
  and [pair checks](tests/category_pairs.sql).

Next: choose and document a licensed real dataset, map its fields and statuses,
then build the planned Power BI dashboard and write evidence-based insights.
The dashboard design is a specification; no PBIX or real-data report is included.

