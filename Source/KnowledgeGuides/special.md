# Special processes

Choose the branch supported by actual documents. Each line describes evidence to read and the boundary that needs explicit task scope.

## Quality and returns

Determine inspection relevance, inspection rule or inspection setup, quality document or inspection lot, stock type and location, sample or inspection status, decision and follow-up action. The responsible system can vary. A decision and its stock movement can finish at different times. Check both. Do not release blocked or inspection stock to clear an availability issue. For returns trace original reference, returns delivery, receipt, inspection, logistical disposition and any separate commercial processing.

## Production supply

Distinguish delivery-based integration from advanced production integration using the production material request (PMR). Match manufacturing order and component, production supply area (PSA), control cycle or staging setup, batch, unit, requirement time and staging method. For single-order versus cross-order staging check allocation at the proper level. Look for existing PSA stock, open and confirmed staging WTs, prior consumption, reversal and residual supply. Stock staged is not proof of consumption. On a missing component trace requirement → staging proposal → WT → PSA balance → actual issue or backflush → ERP document. Finished-goods receipt and putaway are distinct flows. Check by-products, reversed postings and leftover stock before clearing the PSA.

## Work centers, VAS and kits

For deconsolidation match mixed HU contents to destination groups, workstation and repacked child HUs. Verify each child's next step. For value-added services inspect VAS order, reference, packaging specification, work center, activities and recorded completion. Distinguish packaging materials consumed from products being packed. For kit to order follow the sales demand, kit header, components, quantity ratio and final HU. Kit to stock supplies inventory. For reverse kitting verify component identity and recoverable quantity. Check shortages per component before concluding the full kit quantity is possible.

## Yard, shipping and receiving

Determine whether the design uses traditional EWM vehicles and transportation units or freight-order-based Advanced Shipping and Receiving. Avoid requiring a TU in a flow driven by a freight order. Trace external reference → stop or appointment → checkpoint and arrival → yard location → door and staging assignment → load or unload status → departure. Compare times in the correct time zone, doors, delivery assignment, seals and HU totals. Distinguish physical departure from the SAP status update. Never record physical events based solely on a scheduled time.

## Material flow system

Use display-only diagnosis for live automation. Trace HU, WT, source and destination communication points, segment, PLC and channel. Compare sequence number, sent/received telegram, acknowledgment, error, retry and timestamp. An acknowledgment can reflect transport acceptance rather than physical completion. Correlate with the last independently confirmed physical location. If SAP and equipment disagree, involve the responsible controls operator. Do not send telegrams, clear handshakes, release equipment or move an HU in software to force agreement. Preserve sequence and evidence.

## Labor and workload

Distinguish planned workload, executed workload, measured duration and engineered standard. Check activity, work center or resource, unit basis, travel distance, shift calendar, indirect time and missing timestamps. For comparisons isolate the same process and workload mix. Report aggregate operational bottlenecks and data-quality gaps. Avoid attributing a warehouse delay to an individual from incomplete task timestamps.

Sources QM, RET, PRODINT, PMR, CONS, VAS, KIT, YARD, ASR, MFS, PLC and LAB in [the index](sources.md).

## Hazardous substances, shelf life and compliance (HAZMASTER, SLED)

Check the actual deployed product compliance model and applicable master data before investigating a putaway refusal. In the historical hazardous substance master flow, verify substance/product assignment, applicable hazard rating, warehouse/storage type restrictions and temporary blocks, storage eligibility checks, and activity-specific RF or WT texts. Use site-approved storage compatibility and compliance decisions. For dangerous goods transport, check document-specific requirements separately with the compliance owner.

For the inbound remaining shelf-life check, compare item status DSL where enabled, batch best-before/expiration date, delivery date and minimum remaining shelf life from effective product data. The documented check compares the expiration date to delivery date plus minimum shelf life. Inspect configured status and rejection before attributing a GR issue to stock removal FEFO. Use separately authorized disposition and recorded quality evidence if approval of an exception is required.

## Kanban integration (KANBAN)

Identify the control cycle, replenishment strategy, supply and demand locations, container and actual status. Trace the empty signal and linked warehouse replenishment documents to source removal, PSA delivery and full signal. Depending on the configured scenario, either IM or EWM may manage the destination. Compare demanded and delivered quantities and physical scan evidence. Avoid triggering a second replenishment while the previous request is active.

## Proof of delivery (POD)

Where available, link the ERP PoD-relevant delivery/item to EWM activity history. Trace customer-reported actual quantity and difference reason through PoD replication, picking, packing, staging and GI. Compare HU splits and shipment evidence before attributing a difference. The historical EWM PoD analysis supports warehouse monitor and measurement-service reporting. Check synchronization and reporting interval.
