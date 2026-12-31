# From request to executed work

## Identify the first failed stage

| Symptom | Inspect first | Next distinction |
|---|---|---|
| Request item with no WT | Relevance, requested and remaining quantity, splits, wave, holds, process type, PPF or job log | No trigger, trigger failed, or no eligible source/destination |
| WT exists with unexpected bin | Determined process type, actual search sequence, eligible stock, section, capacity and storage process | Intermediate leg versus incorrect final destination |
| Too many WOs | Compare queue and activity area per WT, WOCR and log, packing and consolidation | Mandatory split versus rule limit or fallback |
| Work exists but RF finds none | WO status, assignment, queue, resource and selection constraints | Ineligible work versus lower priority, locked work or already assigned |
| Confirmation accepted but flow stalls | Actuals, exception, next step, HU nesting and follow-up actions | Partial, residual or intermediate work versus missing trigger |
| Task appears twice | Compare WT IDs, leg, document item, HU, status and creation time | Split, follow-up, cancel/recreate or duplicate |

## WO creation rules

Trace backward from one unexpected WO and one comparable successful WO. Use the activity area for the actual activity, source/destination determination and bin sorting. Check queue determination at task level and resulting WO. Compare WOCR search sequence, applicable filters, limit values, inbound and execution sorting, subtotal or grouping rules, consolidation group, packing profile and fallback rule. Verify weight, volume, capacity, conversion and rounding master data before changing a limit. Two tasks with the same product can require separate work packages.

Use display logs or an available nonposting simulation in the correct release. Record selected WTs, sort order, first separating field, limit consumed before/after the next task and expected result. Never cancel live WOs merely to see if a rule behaves differently.

## Process and layout control

Process-oriented storage control (POSC) defines required business steps. Layout-oriented storage control (LOSC) evaluates physical routing afterward and may add intermediate moves. Trace the HU's assigned storage process, external steps and internal functions, current and completed steps, relevant workstation, final destination and next task. Compare source/destination types, routing conditions, identification or pick points, storage groups and resource constraints. Verify HU requirements and process completion at each step.

Example: unloading → deconsolidation → putaway can include an extra transfer point. If work ends at the deconsolidation station, check the workstation completion, resulting child HUs and next-step creation before creating a direct move. A direct move can bypass required steps.

## Resource and RF diagnosis

- Distinguish a **work queue** selecting WOs from a **qRFC queue** transferring messages. Record warehouse, user/resource, group/type, device presentation, current logical transaction, queue, operating environment and exact RF prompt.
- For system-guided work inspect resource-specific queue assignment and resource-group sequence, allowed work and execution constraints, existing WO assignment, availability, priority, due time and locks. Compare to a successful resource in the same shift. Never impersonate it or seize active work to test.
- For a scan failure compare expected field, verification profile, actual raw format, barcode application identifiers, leading zeros, check digits, separators, quantity UoM, device suffix and screen flow. A keyboard wedge can send Enter automatically. Avoid double confirmation. A valid HU ID can be wrong for a prompt requiring a bin or source verification.
- For a custom RF screen trace menu → logical transaction → step and function code → presentation/display profile → screen/field verification → next step. Capture message details with no secret scans. Distinguish a device-specific problem from one affecting every presentation.
- For exceptions verify business context, execution step, permitted code, internal mapping, follow-up workflow and remaining quantity. Check configured consequences for zero confirmation, short pick, bin denial, alternative bin and damage. Never substitute a familiar code from a different warehouse.

## Replenishment

Identify the configured method and trigger. Planned replenishment evaluates thresholds. Order-related replenishment considers demand. Automatic replenishment can follow WT confirmation. Direct replenishment can be triggered during picking by an applicable exception. Check fixed-bin or storage-type configuration, min/max, minimum replenishment quantity, units, eligible reserve stock, pending incoming WTs and demand horizon. Test whether rounding changes the proposed amount. A scheduled run, replenishment request and completed refill are distinct events. Verify reserve removal, destination and resulting pick availability before retrying a shortage.

Sources WT, WO, WOSIM, CTRL, RF, RFUI, EX, QUEUE, REPL, TWO in [the index](sources.md).

## Storage-bin capacity diagnosis (CAPCHECK)

Trace the candidate bin and exact capacity method in storage type settings. Compare consumed versus available capacity, pending WT reservations and the putaway quantity in compatible units. For weight/volume compare product data, packaging and HU contributions where configured, then the bin limits. For other capacity measures verify consumption per product or HU. Inspect the determination log for the failed capacity test instead of assuming a visually empty bin has no reservations. A larger limit should be supported by verified physical dimensions and safe capacity.
