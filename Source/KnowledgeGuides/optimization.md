# Warehouse monitoring, controls, analytics and optimization

## Monitor methods and consistency diagnosis (MONMETHOD, CHECKFLOW)

For a custom monitor node identify monitor profile, warehouse, tree node, object class, displayed selection fields, variant and resulting object keys. Determine the invoked method and compare with standard monitor documentation. Some methods create real WTs or change records. For example, available stock method /SCWM/STOCK_CREATE_WT_MON offers limited ad hoc product WT creation. Prefer a display method if investigating; evaluate write methods against the actual requested action.

For inconsistent outbound document flow, SAP support content describes /SCWM/CHM_LOG → Ad-hoc → Outbound Delivery Process → Document Flow → Check Document Flow, subject to Note 3128961 or equivalent support package. Confirm that the check exists, limit to affected keys, collect findings and correlate document flow and existing WTs. Diagnose and distinguish an application inconsistency from unfinished processing. Check the repair documentation and dependencies for the exact finding before any corrective tool; rerun display checks after approved correction. Never treat every suggested repair as an authorized action.

## Measurement services and KPIs (MEASURE, MEASURE2)

Where available, inspect basic measurement service (BMS), tailored measurement service (TMS), selection variant, warehouse base unit, time horizon, snapshot and schedule. A tailored measurement can restrict the base service to an activity area or other parameters. Compare source objects and selections before changing a measure or its background job. Document denominator, inclusion/exclusion, unit and timezone. For each dashboard calculate from clearly defined grain:

| Metric | Grain and calculation |
|---|---|
| Open WT backlog | Distinct current open task keys by activity, age and queue, excluding canceled history |
| On-time completion | Completed tasks or deliveries with valid deadlines, actual completion at or before deadline divided by eligible completions |
| Dock-to-stock | Elapsed time between actual receipt or arrival and defined final putaway, per receipt/HU, with partial receipts handled consistently |
| Bin utilization | Occupied eligible bins divided by eligible bins, separately from weight/volume or capacity utilization |
| Inventory accuracy | Counted object keys within defined tolerance divided by counted keys, with quantity/value differences reported separately |
| Picking productivity | Confirmed actual quantities in compatible units per measured work time, stratified by travel and task type |

Use [stock reconciliation](inventory.md) for comparable units and snapshot time. Report incomplete measurements and sample size. Use group measures for workload optimization.

## Reorganization and pick paths (REORG2, PATH2025)

For warehouse reorganization distinguish slotting proposals, temporary destination determination and actual stock relocation. Reorganization may use a warehouse request, wave and WO. Temporary bin determination makes no reservation, so verify final availability and movement after any plan. Compare current bin, demand, target bin and capacity, open tasks, replenishment and travel distance. Prioritize test batches and ensure no conflict with live allocations. Confirm each resulting HU/bin before assessing savings.

S/4HANA 2025 FPS02 introduces pick-path optimization for WOs, including grouping eligible single-HU orders and optimized sequencing using source bin position. Verify feature availability, grouping criteria, actual optimization and any BAdI settings. Compare source-bin distances, compatible work, queue/priorities, cart capacity, execution order and actual travel against a controlled baseline. Running an optimization that changes live WOs requires the requested scope.

## Packaging and units (PACKDET, UPB, BATCHUOM)

For a missing or incorrect packaging determination check process-specific condition keys, access, valid record, active specification and eligible levels. Verify quantity, weight, volume, dimensions, packaging material and target units, then inspect the actual receiving or shipping process. Unified Package Building is an additional solution capability used in supported processes; establish the actual engine and whether packaging specifications, packing instructions or other supported inputs provide the rules. Distinguish the proposed packing hierarchy from created HUs.

For batch-specific units confirm material and batch-specific conversion, proportion versus product unit, the source of actual conversion, base quantity versus alternate quantity and allowed warehouse operations. Treat catch weight and batch-specific units as distinct configured models. Document both quantities and their precision through WT, stock, ERP movement and reversal. Never derive actual measured weight from nominal conversion when physical weight is required.

## RF exception determination (RFEX)

Determine execution step, business context, exception code and assigned internal processing behavior. Compare screen, activity, source versus destination verification, permitted role and actual quantity; then inspect follow-up tasks, alerts, differences and remaining delivery demand. Avoid using the same visible error code from a different business context without comparing its effects. Record the actual exception reason from the operator.

## Engineered labor standards (ELS)

Compare planned and executed workload for the same activity and unit basis. The confirmation may provide resource identity, starting location, speed and measured travel details that were unavailable at initial planning. Check standard time determination, formulas, conditional parameters, travel distance model and applicable enhancements. Distinguish actual elapsed execution from the adjusted engineered standard. Investigate missing or extreme records before aggregating.
