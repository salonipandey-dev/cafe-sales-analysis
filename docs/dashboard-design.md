# Power BI dashboard design

## Business objective
Identify revenue-driving categories and understand order size and basket composition.

## Report layout
- Top row: gross revenue, eligible orders, average order value and units sold cards.
- Middle: horizontal bar chart of category revenue and a category revenue share chart.
- Bottom: basket type order counts and category pair table with support, confidence and lift.
- Footer: source, currency, coverage, excluded rows and gross revenue definition.

## Data preparation
From the repository root, create the local export directory and run the synthetic demonstration export:

```sh
mkdir -p exports
psql -X -v ON_ERROR_STOP=1 -d cafe_analysis -f sql/sample_data.sql -f sql/export_dashboard.sql
```

For a validated real staging table, omit the sample loader and connect to the database containing `cafe_sales`. The [export script](../sql/export_dashboard.sql) creates six CSV files in `exports/` from one PostgreSQL snapshot. It uses client-side `\copy`, so the files are on the machine running psql. Import the CSVs into Power BI via Get Data → Text/CSV. Temporary views are not available in a separate Power BI connection.

| File | Grain |
| --- | --- |
| `dashboard_kpis.csv` | One overall KPI row |
| `category_revenue.csv` | One row per category |
| `order_value_distribution.csv` | One distribution summary row |
| `basket_mix.csv` | One row per basket type |
| `category_pairs.csv` | One row per unordered category pair |
| `sales_audit.csv` | One quality and reconciliation row |

Set numeric fields to appropriate numeric types in Power BI; set category and basket labels to Text. Blank numeric fields are undefined ratios or statistics, not zero. Treat percentages as percentage points (for example, 40 means 40%); do not apply the Power BI Percentage format without dividing by 100 first. Import the audit separately and verify the reconciliation difference is zero. Exports are gitignored, contain aggregate outputs only, and can still contain sensitive business data. The script overwrites named CSVs; if it fails, discard the partial export and rerun before refreshing Power BI.

Keep each output at its original grain: one KPI row, one row per category, one row per basket type, and one row per unordered category pair. Do not join these aggregates directly or sum category order counts to obtain total orders.

## Validation
The synthetic fixture should show gross revenue 375, eligible orders 4, average order value 93.75, and three active categories. Category revenue is Coffee 150, Tea 150 and Bakery 75. These are fixture values, not real business findings.

For an initial static report, do not enable cross-filtering between unrelated aggregate tables. For interactive date and category filters, build a validated order-line fact model with appropriate dimensions and measures; the current input contract has no date column.

## Status
Design specification only. No PBIX file or real-data dashboard has been created.
