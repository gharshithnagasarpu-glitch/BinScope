# Migration, manufacturing and warehouse services

Select the branch by business reference and installed release. Source codes link to [SAP documentation](sources.md). Check scope before transferring a procedure across editions.

## Initial warehouse stock migration (MIGSTOCK)

For the S/4HANA staging-table object EWM_STOCK_2, verify the object alias and version in the project. It loads initial EWM balances only. Establish how IM balances will be supplied separately. Never treat a rerun as a delta.

1. Define a cutoff per warehouse. Capture source totals by product, batch, owner, stock category, special stock reference and unit. Keep bin, HU hierarchy and serial detail for physical checks. Confirm master data and bin readiness.
2. Isolate exclusions before loading. For this object check negative quantities, delivery references, quality inspection, open PI on stock or bin, differences still awaiting processing, stock on resources or TUs, alternative HU identifiers, individual HU statuses and custom fields. Record each exclusion with its quantity and resolution owner. Preserve the original stock classification.
3. Validate the supported special stock references, batch keys, serial uniqueness, parent-child HU links and units. Test one representative case per supported variant in an authorized rehearsal. Count stock at the content level once.
4. Balance the source extract against eligible plus excluded rows. Within eligible rows reconcile accepted, failed and unresolved keys. After interruption look up existing target stock and load logs before deciding retry eligibility.
5. Compare loaded EWM stock by bin and HU with the eligible snapshot. Compare IM at its own storage-location level after mapping stock types and aligning times. Use [inventory guidance](inventory.md) and inspect /SCWM/ERP_STOCKCHECK results where applicable. A discrepancy report alone does not authorize an adjustment.

## Direct production goods receipt (SYNCGR, GMAPI)

For a receipt with a material document but no inbound delivery, check embedded versus decentralized EWM and whether synchronous IM posting was configured for the movement. The documented synchronous production route requires embedded EWM. Trace production order or confirmation, material document item, warehouse stock and any automatic putaway WT. An absent delivery or queue alone cannot establish failure. On cancellation compare original and reversal material documents, open task cancellation and confirmed movements separately.

For interface design, SAP S/4HANA 2025 documents expanded /SCWM/IF_API_IM_GOODSMVT support for receipts and reversals, including standard vendor and stock transfer PO items. Check movement types 101/102 or supported copies, item eligibility, packed versus unpacked input and nested HU structure in that release. Verify the installed interface and permitted use before suggesting code. Never repeat an uncertain posting to test connectivity.

## JIT supply and JIS customer shipping (JIT, JIS)

- Internal replenishment from an EWM-managed source. Trace JIT call → control cycle → stock transfer for JIT call (WMR) → component group and material item (DLV) → WPT and consolidation group → picking tasks → staging at the production supply area. Check whether the destination uses IM or EWM. Distinguish picked, staged and consumed quantities. A PMR search alone can miss this flow.
- Embedded supply-to-customer JIS, documented for 2025 FPS01. Match the sequenced group to outbound delivery items and lowest-level pick HU references. Walk up the packing hierarchy to find the highest-level HU moved by the task. If already staged, check confirmed history for automatic processing before reporting missing work. Never sum parent and child contents together.

## Kit to stock and reverse kitting (KITSTOCK)

The legacy SAP Library describes production-order and local VAS initiation. Verify which route exists today. For local initiation check ERP acceptance of EWM-originated deliveries. Trace the kit, components, ratios, VAS reference and each receipt and issue. For reverse kitting compare the kit quantity consumed with actual recovered components and documented losses. A missing component receipt requires investigation before further assembly or disassembly.

## Wave cartonization (CARTON)

For a missing planned shipping handling unit (PSHU), inspect the wave number, warehouse, cutoff and job selection for /SCWM/R_CAP_WAVE. Verify membership of the actual split item and the process profile option to create PSHUs for waves. Compare requested, already packed and remaining quantities against existing PSHU items. Check the algorithm and packaging constraints after proving selection. A plan is separate from the physical shipping HU. Before replanning preserve existing assignments and identify downstream picking work.

## HU printing (HUPRINT)

For classic PPF-based output, trace HU event → action determination → schedule condition records for form, printer and spool → processing log → spool request → device. For a missing shipping label, check HU_SHPLABEL where delivered. No action suggests a different investigation from a completed action with a failed spool. Compare a working HU at the same workstation. Match printer, copies, identifier and timestamp before any authorized reprint to prevent duplicate labels. Confirm actual output separately.

## Dock appointments (DAS)

Identify standalone versus locally integrated scheduling. For standalone bookings check loading point, slot, duration, time zone and workload. In integrated EWM match the appointment to its TU or vehicle activity, including the visit, then compare status timestamps on both sides. For outbound appointments check the shipping cockpit where available. Distinguish planned arrival, checkpoint event and door occupancy. Verify which event is missing before rescheduling.

## Warehouse billing (BILL)

Determine whether the business sells warehouse services under a forwarding agreement or purchases them under a freight agreement. Trace TM agreement and validity → EWM measurement request → service quantity and unit for the period → transfer to TM → charge calculation → settlement. For a missing charge compare agreement scope and dates, request creation, measurement, transfer acknowledgment and calculation in order. For a duplicate compare overlapping periods, resubmissions and settlement references. Report the first divergence without triggering new settlement or retransmission.
