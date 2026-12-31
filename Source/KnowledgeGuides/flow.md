# Delivery execution playbooks

These are investigation paths. Follow the configured sequence and the user's scope. For a request to perform one step, stop at that step and its verification. Route remote interactions through [Windows App](windows.md).

## Receive and put away

1. Identify PO, ASN or inbound delivery, source system, EWM inbound document and item. Compare product, expected versus received quantities, UoM, batch, serial requirements, expiration and HU hierarchy. Verify warehouse and supplier or ship-from if needed.
2. Determine arrival, TU, door, staging, unloading, GR, quality and putaway relevance separately. GR can precede or follow other steps. Use the actual status profile and flow. Check whether a goods movement document already exists before posting.
3. For a requested GR, match physical receipt evidence, item selection, posting date, partial quantities, units and disposition. A header action may cover every item. Resolve mismatched quantities, tolerances or quality holds first. Verify GR status, document reference and resulting stock category. Check ERP acknowledgment if required.
4. For missing putaway work inspect warehouse request relevance, existing and canceled WTs, HU versus product level, current storage step, process type, automatic action log, destination search and capacity. Check whether an intermediate work center or inspection is expected. If an appropriate WT already exists, trace its WO and queue.
5. For requested confirmation match source HU/bin, actual product quantity and destination against evidence. Verify WT outcome, exception, successor leg, current HU/bin and final putaway status. A completed unload step alone proves little about final storage.

| Observation | Discriminating check |
|---|---|
| ERP delivery exists, EWM search empty | External reference field, distribution relevance, receiving warehouse mapping, document flow and integration errors |
| GR posted, quantity unavailable | Quality, blocked or returns category, availability group, open WT or special stock |
| WT creation finds no bin | Read creation log and determine whether failure occurs before storage type selection, during section/bin search or during eligibility/capacity check |
| HU at work center | Read current process step, required completion, deconsolidation, inspection, VAS and next task |
| EWM GR complete, ERP unchanged | Check goods movement reference and message path before any replay |

### If the remote session drops on Post

An old screen behind a timeout is stale. Reconnect, identify the original item and compare the receipt history, previous received quantity, posting time, signed movement and reversal references. A cumulative 5 EA can be a prior receipt. If EWM has posted and ERP acknowledgment is pending, investigate the interface and do **not** post GR again. If partial, pending or ambiguous, report the unresolved amount and stop. Only retry a verified failed, unposted action within the original scope, with physical evidence and current approvals. Check the first retry before considering any further action.

## Pick and ship

1. Resolve sales or stock transport order → ERP delivery → EWM outbound delivery order (ODO) and item(s). Distinguish actual outbound delivery from the ODO. Read delivery blocks, date/time, route, staging, door, stock attributes and quantity splits.
2. Check wave eligibility and assignment, template and option, cutoff, scheduled release, capacity, log and actual created tasks. An item can be deliberately processed without a wave. A released wave may have exceptions for a subset. Check for two-step picking with a collective withdrawal followed by allocation before declaring missing work.
3. If no pick WT exists, compare required stock attributes with eligible availability. Check date/batch criteria, search sequence, removal rule, handling-unit constraints, replenishment and locks. For existing tasks, inspect WO, queue, resource, source HU and exceptions. See [execution](execution.md).
4. At packing, compare picked quantity to contents, nested HUs, consolidation rules, packaging material, weights and serials. Check repacking and any open packing workstation step. Do not infer PGI from a printed label. A reprint can create duplicate physical labels.
5. Trace staging and loading by destination, HU, route, door and applicable TU or freight order. Confirm requested goods issue scope, actual dispatch evidence, dates, blocks and partial quantities. Verify GI status and document references, quantity effects and ERP update. Distinguish successful dispatch from a delayed interface.

## Exceptions, cancellation and return

- **Short pick** — Match target versus observed actual, missing quantity, UoM and affected task. Check permitted exception codes and configured consequences such as residual work, quantity adjustment or difference processing. Resolve whether to repick or reduce demand with the user.
- **Cancel or reverse** — First identify the latest completed event and any downstream packing, loading, GI, billing, consumption, inspection or movements. Open task cancellation, cancel picking, return to stock and reverse goods movement are distinct. Inspect reversal eligibility, periods, downstream dependencies and physical location. Use the supported workflow for the actual release. Never apply a generic reverse sequence to everything.
- **Customer return** — Follow the returns order and inbound reference to receipt, inspection decision, disposition, follow-up movement and credit process where relevant. Verify stock remains segregated until accepted. A credit decision is separate from returning an HU to a bin.
- **Cross-docking** — Check planned linkage or opportunistic match to outbound demand, quantities already allocated and transfer path. A missing final putaway can be correct. Confirm the flow to the outbound staging area.


### Inbound cancellation: distinguish the business outcomes

Open the exact delivery in display and trace each item's DGR (goods receipt), DPT (putaway), DCO (completion), predecessor references, packed quantity, WT history and GR/reversal material-document flow. Header completion does not prove every split has the same remaining quantity. Determine whether the source is external procurement, production, a return, STO, or synchronous goods movement; a warehouse display with missing PO/LE reference alone is not proof of any source. Ask what actually happened physically and whether the intention is to invalidate an unreceived delivery, correct an erroneous receipt, or send genuinely received stock back. These actions differ in inventory, accounting and integration effects.

| Observed state | Supported decision path (verify release and configured process) |
|---|---|
| Unreceived, warehouse activities not started | In `/SCWM/PRDI` inspect the configured Reject action, item quantities and reference process. In decentralized IDN/PDI, rejection normally sets quantity to zero through I004 (or applicable I001) and closes the ERP delivery; I004 is not a partial-quantity receipt reversal. Deleting a PDI may cause recreation from the active IDN. Do not assume delete and reject are equivalent. |
| Open putaway WTs | Check exact affected tasks and cancellation eligibility before GR reversal. Automatic PPF can regenerate open WTs after cancellation; if it does, stop and investigate instead of repeatedly canceling or disabling PPF. |
| GR posted, final putaway not complete | Use the original delivery's standard reverse-GR function only if eligible. During processing, release-supported difference/correction paths (including confirmation correction within delivery-completion delay) depend on real receipt evidence and task state. |
| Final putaway completed, external procurement | SAP S/4HANA 2025 FPS01 documents stock-level reversal via `/SCWM/MON` → Stock and Bin → Physical Stock → Reverse after Putaway, and API `/SCWM/IF_API_RVS_STOCK_PTWY`. Verify the actual release, eligible source, stock trace, authorization `/SCWM/SLFU` RS, and applicable decentralized ERP version-control setting. The monitor method excludes serialized goods. This updates PO scheduling lines and LE document flow but does not modify the completed EWM/LE delivery quantities; it is not delivery deletion. |
| Final putaway completed, production receipt | SAP's 2023 production-HU scenario uses the monitor's Production Overview/Completed HU and the eligible Reverse Completed HU method. The 2023 documented process excludes unpacked stock, partial packed quantities, external procurement, serialized and catch-weight material; additional platform/version-specific prerequisites apply. Inspect manufacturing reference, original HU, subsequent WTs, posting changes, stock references, order and status. Never generalize this production-HU path to arbitrary completed deliveries. |

Before stock-level reversal, reconcile exact product/stock identifiers, batch, owner, party entitled to dispose, HU/bin, receipt and all intervening movements, inspection reference and quantity/UoM. Q3/Q4 are typically quality-inspection stock in SAP examples but local stock type and availability group assignments determine the meaning. An inspection reference (not merely a Q stock label) may block a reversal: KBA 3659741 describes `/SCWM/GM401` in S/4HANA 2025+. Check actual lot/document flow (Q01/Q03 where applicable), usage decision, and references. Never change inspection status, availability group, posting period, or stock type merely to circumvent a reversal restriction. A genuine return to supplier is a separate action; a return GI (typically movement 122) does not substitute for a receipt reversal (typically 102). For synchronous movements use the synchronous reversal route.

If a display or action raises `/SCWM/MD036`, record the failing step and identifiers. Compare the document item's actual entitlement against the authorized warehouse, not a guessed user default. The SAP public KBA previews point to plant/logical-system/BP assignment (`/SCWM/TMAPPLANT`) and ERP storage-location/availability-group mapping (`/SCWM/TMAPSTLOC`); this is a diagnostic lead, not confirmation of the fix or permission to alter shared customizing. Compare an authorized valid control item if needed. If the GUI raises a party validation error even on opening the transaction, do not conclude the document itself is corrupt before its actual item is inspected.

After any authorized cancellation, verify exact item/header readback and document flow: expected quantity/status (or unchanged historical delivery in a supported stock-level reversal), original/reversal goods-movement reference, correct physical stock and signed quantity, and applicable ERP acknowledgment/PO schedule line. Record any blocker, avoid speculative fallbacks or repeated postings, and distinguish cancellation from a mere correction. If visible target differs from previous context or actual physical events are uncertain, clarify before committing.

Official source anchors (checked December 2026; SAP Help release pages and public KBA previews; full KBA remedies require SAP for Me access):
- [Inbound IDN/PDI rejection versus deletion](https://help.sap.com/docs/SUPPORT_CONTENT/sewm/4396876918.html); [KBA 2900856 automatic PPF regeneration](https://userapps.support.sap.com/sap/support/knowledge/en/2900856); [KBA 2551912 GR reversal blockers](https://userapps.support.sap.com/sap/support/knowledge/en/2551912).
- [S/4HANA 2025 external procurement GR reversal](https://help.sap.com/docs/SAP_S4HANA_ON-PREMISE/9832125c23154a179bfa1784cdc9577a/2843794c775b47e8bedba5740519072d-227.html); [2023 production-HU reversal constraints](https://help.sap.com/docs/SUPPORT_CONTENT/sewm/5008445770.html); [production-HU reversal documentation](https://help.sap.com/docs/SAP_S4HANA_ON-PREMISE/9832125c23154a179bfa1784cdc9577a/7901b930d51f4ea9aa290848fb0cb5ec.html).
- [KBA 3659741 QM reference constraint](https://userapps.support.sap.com/sap/support/knowledge/en/3659741); [QM stock type behavior](https://help.sap.com/docs/SUPPORT_CONTENT/sewm/5332109147.html); [GR reversal versus return GI](https://help.sap.com/docs/SUPPORT_CONTENT/sewm/4206887639.html); [QM inspection document flow](https://help.sap.com/docs/SAP_EXTENDED_WAREHOUSE_MANAGEMENT/3d97bec9bf1649099384bb8167df3cf2/a9c9395c-ae7c-4bfe-88dc-00b614926e7f.html).
- [KBA 3803236 /SCWM/MD036](https://userapps.support.sap.com/sap/support/knowledge/en/3803236); [KBA 3686762 /SCWM/MD036](https://userapps.support.sap.com/sap/support/knowledge/en/3686762); [SAP decentralized integration guide: plant/BP and warehouse links](https://help.sap.com/doc/00ec86f8eab247aba7cc473a8503029a/2021.002/en-US/HTG_Integration__Decentralized_EWM_based_on_SAP_S4HANA.pdf#page=74).


Sources GR, GI, PICK, WAVE, TWO, XDOCK, RET, REVGI, REVGR, DELIVERY, BATCH in [the index](sources.md).
