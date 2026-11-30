# Café sales analysis plan

## Business question
Which product category earns the most revenue from completed orders?

## Data requirements
Identify the actual dataset and document its source, license, row grain, currency, date range and status definitions. Required logical fields are order ID, product category, order status, quantity and unit price (or a documented line revenue field).

## Workflow
1. Inspect data types, missing values, duplicates and status values.
2. Confirm the grain and whether discounts, refunds and taxes are included in revenue.
3. Filter to completed orders using the verified status mapping.
4. Aggregate line revenue by category and rank descending, retaining ties.
5. Reconcile category totals with overall eligible revenue and disclose excluded records.
6. Visualize revenue by category and report limitations and business implications.

## Deliverables
- Data dictionary and quality checks
- Reproducible SQL analysis
- Category revenue chart and written insights

No dataset or results have been validated yet. Do not interpret planned metrics as observed findings.
