# Find the object and trace document flow

Use [Windows App](windows.md) for interaction. These are common entry points. Verify the transaction title and available functions against the actual system. A missing favorite says nothing about availability.

| Need | Entry point | First read |
|---|---|---|
| Warehouse-wide investigation | `/SCWM/MON` | Warehouse and monitor profile, then appropriate object node |
| Inbound delivery | `/SCWM/PRDI` | Maintenance-capable. Remain in display, inspect reference, item status and document flow |
| Outbound delivery order | `/SCWM/PRDO` | Maintenance-capable. Inspect reference, wave, picking, GI and splits |
| Product settings | `/SCWM/MAT1` where available | Product, warehouse and party entitled to dispose, display only |
| RF context | `/SCWM/RFUI` | Prefer the monitor for diagnostics. Logging a resource on or opening system-guided work can allocate work |
| WT or WO confirmation | `/SCWM/TO_CONF` | Execution screen. Use monitor history for a lookup |
| Compare EWM with IM | `/SCWM/ERP_STOCKCHECK` where available | Comparison results only. Correction and posting are separate actions |
| Application log | `SLG1` where available | Object, subobject, time and external ID. `/SCWM/ACTLOG` controls logging |
| qRFC | `SMQ1` sender, `SMQ2` receiver | Match direction and system before interpreting queue |
| Gateway request | `/IWFND/ERROR_LOG` | Match service and timestamp in the relevant Gateway system |

## Monitor investigation

1. Open the monitor. Read warehouse and monitor selection. Prefer the user's existing valid profile. Node names and methods can be customized. Look for Documents, Stock and Bin, Physical Inventory, Resource Management, alerts or equivalent localized nodes.
2. Use the most selective supported key. Check inclusion/exclusion, intervals, creation versus confirmation date, open versus all, variant defaults and result limit. A blank ALV is inconclusive until filters, warehouse, system, archival and authorization are checked.
3. Use related-object navigation from the selected row or copy its exact key into the next display selection. Monitor **methods** can change data. Use display or drill-down links for investigation. A refresh may overwrite a row selection. Match keys again.
4. Trace at item level. Record the reference category and any leading zeros, parent and split, requested, processed and residual quantity with UoM. Use document flow for successors. A completed header can hide canceled, split, short or excluded items.
5. Read open and historical WTs separately. Distinguish product WTs from HU WTs and repeated legs of a route. Collect warehouse, WT, status, source, destination, HU, actual quantity, exception, WO, queue, resource and timestamps where relevant. A WO groups executable work. A wave groups demand before or during release. Neither identifies a unique delivery item.
6. Refresh once after processing. Quote the latest confirmed event and earliest missing expected event. If downstream evidence is unavailable, state exactly which boundary is unverified.

## Choose the starting key

| Supplied key | How to narrow | Avoid |
|---|---|---|
| PO, sales order or reference delivery | Look up related deliveries using the correct reference category, logical system and item. Check multiple deliveries | Assuming ERP and EWM numbers match |
| Delivery number | Identify inbound, outbound order or actual outbound delivery. Search EWM and external reference fields separately | Combining split successors |
| HU or SSCC | Search external identification, inspect parent, children, contents, current position and task history | Counting both outer and inner quantities |
| Bin | Check physical stock and HUs, source and destination open tasks, blocks and PI status | Equating an empty available-stock list with an empty bin |
| Product | Include batch, stock type, owner, entitlement, special stock, bin and relevant unit | Adding unlike units or categories |
| WT or WO | Match warehouse, number, open/history, then related task, order, resource and originating request | Inferring confirmation from assignment |
| Wave | Check item assignment, times, release log and actual WTs | Releasing to test a hypothesis |
| Error only | Get message details, exact step, time zone and one affected key | Searching the web with private document values |

## Worked trace

An order has 30 EA. Two pick WTs for 12 and 8 EA are confirmed, 6 EA are open, and there are no cancellations or quantity adjustments. With one pick leg per unit, 10 EA are unpicked and 4 EA lack a pick WT. Look for a split, failed creation log, wave exclusion or shortage for the 4. A staging task for the first 20 EA does not raise picked quantity to 40. Verify the items before proposing any new task.

Sources MON, DEL, TERM, PROD, CONF, RFUI, COMP, LOG, Q, GATE in [the index](sources.md).
