# Implementation and configuration

## Establish the design

Identify product, release, feature scope, EWM deployment, connected ERP system(s), client roles and allowed configuration mechanism. Embedded EWM can share a system with S/4HANA. Decentralized EWM has separate system boundaries and master data integration. Check actual integration per object. Do not assume all communication is asynchronous or all master data uses CIF. For public cloud use supported configuration activities and released apps. For on-premise/private deployments verify available IMG nodes in the target release. Separate configuration transport, master data load, condition records and operational activation.

Model the warehouse before suggesting changes. Record plant/storage location to warehouse assignments, business system and organizational mappings. Map warehouse number → storage type → section → bin. An activity area is a logical grouping of bins for an activity and can span types. Check activity-specific bin sorting, work centers, staging areas, doors and yard separately. Trace availability group plus IM stock category to EWM stock types and the corresponding plant/storage location. Confirm owner and party entitled to dispose independently.

## Determination workbench

For each row compare a failed item with a working control. Record input values at the time of determination, candidate records in actual search order, first match or rejection reason, resulting value and any enhancement. Current master data may differ from the document snapshot.

| Decision | Inputs and evidence to inspect |
|---|---|
| Delivery integration | Source system, reference category, ERP delivery and item types, plant and storage location, receiving EWM types, partner, quantity roles, status and action profiles |
| Warehouse process type (WPT) | Warehouse, document type, item type, process-type determination indicator, applicable control fields and generic fallback. Inspect actual WPT category, activity and control flags |
| Putaway | WPT and storage process, putaway control indicator, storage-type search sequence and access strategy, section indicator and search, bin type and HU type checks, storage behavior, mixed storage, addition to stock, capacity and blocks |
| Removal | Required stock characteristics and dates, stock-removal control indicator, quantity classification, WPT, storage type/group search, removal rule, FIFO or shelf-life sequence, packaging and partial HU restrictions |
| Activity and work | Source/destination activity area, sort sequence, WOCR search, queue and resource eligibility. Continue in [execution](execution.md) |
| Packing | Product and warehouse data, packaging material and type, HU type, dimensions, weight and capacity. Check condition application, access sequence, key, validity, active packaging specification, levels, target quantities and units |
| Wave | Item relevance, conditions and template determination, template options, route or time criteria, calendar, capacity and release job |
| Output or follow-up | Identify actual framework first. For PPF inspect assigned action profile, definition, schedule condition, merging, processing time, start condition, method and action log. For printing check form, printer and spool. Reprocessing can send duplicate messages |
| Workstation | Physical bin, storage type role, work center type, layout, assigned terminal, process step and follow-up behavior |
| Slotting | Product attributes and demand, condition determination, proposal and validity. Simulate, compare planned and effective values. Rearrangement can generate physical work and is a separate decision |

## Configuration change package

1. Define the business invariant in measurable terms. Example: one WO should contain compatible tasks for one cart within its verified capacity. Specify exceptions and existing behavior to preserve.
2. Identify the responsible layer. Check master data, existing conditions, configuration and enhancements before proposing a new rule. Use IMG search terms from the workbench and confirm actual activity documentation. Provide exact paths only once verified for that release.
3. Record old and proposed keys and values, dependent assignments, client, transports, import order, data loads, owner and rollback prerequisites. Distinguish a reversible setting from documents or work already generated. Use an authorized development/test context for experiments.
4. Test with fresh documents as well as existing ones. Exercise exact and wildcard determination, partial quantities, alternative UoM, blocked stock, missing master data, capacity boundary, batch/serial controls, split and nested HUs, reversal, duplicate prevention and interface delay as relevant. Capture expected versus actual documents, WT legs, WO, queue, stock buckets, accounting and output.
5. Check other warehouses, process variants and performance or volume effects. For cutover reconcile opening stock and HUs, open documents, queues and jobs at a common timestamp. Verify post-import records, condition validity, master data and one end-to-end flow.

Sources DEP, ORG, BIN, PROD, MD, DELIVERY, WPT, PUT, REMOVE, AVAIL, PPF, SLOT, REARR, WAVE in [the index](sources.md).
