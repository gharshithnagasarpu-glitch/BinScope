# Stock, physical inventory and reconciliation

## Establish the comparison grain

Distinguish physical stock, quantity currently available for task creation, planned incoming stock, and stock recorded in Inventory Management (IM). A quant represents stock with shared attributes. Availability can be managed at a different level from physical stock. Do not assume physical minus every open task equals available.

Record warehouse, plant/storage location, availability group, product, batch, owner, party entitled to dispose, stock type and usage, special stock and its reference, quantity and UoM. For a bin audit include bin, HU hierarchy and applicable stock identifiers. For EWM versus IM compare only common dimensions after mapping. IM may have no bin/HU breakdown. Match effective time and allow for open integrations and goods movements in transit.

### Why stock exists but cannot be picked

1. Display physical and available quantities for the same product and stock attributes. Look at open WTs, staging, consumption, blocked stock, active inventory and inspection. Trace HU and current leg.
2. Compare demanded batch, stock category, owner/entitlement and special-stock reference. Check date criteria, shelf-life, restricted batch, quantity classification and allowed storage types. Determine whether ERP fixed the batch or EWM selects it.
3. Compare base and alternative units using product-specific conversion. For catch weight retain both quantities, measure and tolerance. For serialized stock verify the configured serialization level, assigned serials and actual movement. A missing serial cannot be invented from the adjacent numbers.
4. Inspect actual removal search log and bin/stock eligibility. Do not release holds, post differences or change master data merely to make an allocation succeed.

### Count and difference processing

- Distinguish periodic inventory, cycle counting and configured event-driven procedures. Match PI document/year, item, bin or product scope, physical stock, HU and count unit. Read activation, relevant movement controls, count status, prior count and recount.
- Enter only observed, authorized counts. A blank, a zero and an uncounted line mean different things. Preserve unexpected stock as a finding with identity evidence. Do not expose expected amounts to a blind counter. Apply configured tolerance and recount workflow.
- Separate count entry, recount, PI document completion or EWM adjustment, difference analysis and posting to ERP/IM. Check individual versus aggregated differences, reason, posting date, approved scope and financial impact. Opposing differences can net to zero while individual bins are wrong.
- For mismatch, inspect goods movement references and queue status first. Use a supported comparison display and verify both ledgers after an authorized adjustment. Avoid correction if timing, unit conversion, mapping or missing documents remain unresolved.

## Local comparison helper

Use [reconcile.py](../scripts/reconcile.py) for authorized UTF-8 CSV detail exports already available locally. It makes no SAP calls. Use matching column names on both sides and canonical units, including case. Pass a comma-separated list of common dimensions. Always include the unit column as a key. The helper compares left minus right and reports missing keys separately, even at zero. Output is JSON on stdout. Keep it in an approved location.

```sh
python3 scripts/reconcile.py ewm.csv im.csv --keys Plant,Location,Product,Batch,StockType,Unit --quantity Qty --unit Unit --allow-empty Batch --delimiter ';' --decimal ','
```

It sums every row within each key and reports row counts. Validate that exports exclude headers repeated mid-file, totals, duplicate extracts, hidden filters and unapproved stock mappings. A count greater than one can indicate legitimate aggregation or duplication. It cannot distinguish them. Empty exports are rejected as inconclusive. Grouping separators, scientific notation and formula values in quantities are rejected. Use a clean export rather than guessing how to parse localized numbers. Trailing minus is supported. It never supplies a posting instruction.

Sources QUANT, AVAIL, PI, DIFF, COMP, CHANGE, BATCH, SERIAL, CW in [the index](sources.md).
