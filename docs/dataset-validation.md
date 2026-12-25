# Real dataset validation checklist

Use this checklist before publishing business findings or building a dashboard.

## Provenance

- [ ] Record source URL, publisher, download date, dataset version and license.
- [ ] Confirm permission to redistribute; avoid committing customer identifiers or restricted raw data.
- [ ] Record date coverage, currency, timezone and whether each row represents an order or an order line.

## Mapping and quality

| Target field | Validation |
| --- | --- |
| order_id | Preserve as text, including leading zeros; verify uniqueness at order rather than line level. |
| category | Review missing labels and aliases before normalizing. |
| status | Verify which source statuses mean completed; do not assume missing status means completed. |
| quantity | Parse finite numeric values; investigate zero, negative and missing quantities. |
| unit_price | Parse finite numeric values in a consistent currency; investigate negative and missing prices. |

- [ ] Record raw row count, parsing failures and loaded row count; reconcile these counts.
- [ ] Review duplicate line identifiers if available; do not blindly remove identical rows.
- [ ] Document discounts, tax, cancellations and refunds separately from gross line value.

## Analysis acceptance checks

- [ ] Included rows plus excluded rows equal loaded rows.
- [ ] Sum of category revenue equals total eligible line revenue.
- [ ] Basket group order counts sum to the distinct eligible order count.
- [ ] Average order value equals eligible revenue divided by distinct eligible orders when nonzero.
- [ ] Pair counts never exceed either category's order count; support and confidence stay between 0 and 100 percent.
- [ ] Compare SQL totals with an independent spreadsheet pivot or calculation.

## Dashboard readiness

Publish category revenue, revenue share, eligible order count and average order value only after validation. Include the dataset source, coverage, currency, exclusion counts and metric definitions. Clearly distinguish gross line value from net revenue and profit. Do not infer causation from basket associations.

Status: pending real dataset selection. No real-world results have been validated by this checklist.
