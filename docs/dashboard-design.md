# Power BI dashboard design

## Business objective
Identify revenue-driving categories and understand order size and basket composition.

## Report layout
- Top row: gross revenue, eligible orders, average order value and units sold cards.
- Middle: horizontal bar chart of category revenue and a category revenue share chart.
- Bottom: basket type order counts and category pair table with support, confidence and lift.
- Footer: source, currency, coverage, excluded rows and gross revenue definition.

## Data preparation
Run the PostgreSQL analysis scripts in one session, including dashboard_kpis.sql after category_revenue.sql. Export the resulting views as separate CSV files or materialize approved reporting tables before connecting Power BI. Temporary views are not available in a separate Power BI connection.

Keep each output at its original grain: one KPI row, one row per category, one row per basket type, and one row per unordered category pair. Do not join these aggregates directly or sum category order counts to obtain total orders.

## Validation
The synthetic fixture should show gross revenue 375, eligible orders 4, average order value 93.75, and three active categories. Category revenue is Coffee 150, Tea 150 and Bakery 75. These are fixture values, not real business findings.

For an initial static report, do not enable cross-filtering between unrelated aggregate tables. For interactive date and category filters, build a validated order-line fact model with appropriate dimensions and measures; the current input contract has no date column.

## Status
Design specification only. No PBIX file or real-data dashboard has been created.
