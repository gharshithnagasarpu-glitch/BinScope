# Advanced interfaces and API diagnostics

## Released delivery APIs (INBAPI, OUTAPI, CLOUDAPI)

Choose the API for the actual document (ERP delivery, EWM inbound or outbound delivery order, warehouse task/order, HU). Confirm service version, released operations and deployment support using the SAP API catalog and target metadata. The 2025 FPS02 inbound OData V4 service uses api_whse_inb_delivery_2 and entities WhseInboundDeliveryHead and WhseInboundDeliveryItem. The outbound service documents WAREHOUSEOUTBDELIVERYORDER. Check entity keys with leading zeros, item identifiers, and allowed action scope.

- Read using a bounded filter or exact entity key, follow continuation links and preserve server-side values. Compare business quantities with unit codes and document status. Use metadata for correct types, action parameters and concurrency support.
- Where ETags are implemented, read the current entity version immediately before an authorized update and send the documented concurrency precondition. If a conflict arises, reread the entity and reconcile another user's change before retrying.
- Separate validation errors, authorization, service routing, lock/conflict and delayed processing. Capture sanitized error code, correlation ID and document key. Confirm business state after success or timeout. For bulk integration record each entity result, including partial success and retry eligibility.
- For ABAP enhancements locate released extension points in the actual release, compare standard and custom behavior in an authorized test case, verify active implementations and filters, and use an isolated reproducible test. For OData failures correlate frontend and backend Gateway logs. Never infer a successful physical transaction from HTTP delivery alone.

## External WCU and warehouse robotics (WCU, ISO2025, ROBOT)

Determine whether EWM directs movements through a warehouse control unit, MFS, robot integration services or fleet management. Identify responsible system for task assignment, physical execution and acknowledgment. Match EWM WO/WT identifiers, HU, physical endpoints, external mission/reference, quantity and time. Check sent message and response separately.

Legacy WCU integration describes task messages and movement confirmations using IDocs. In S/4HANA 2025 FPS02, new versions of /SCWM/WMTOID01 and /SCWM/WMTCID01 include ISO unit support alongside SAP internal unit codes. Confirm partner profile, basic type/version, segment metadata, sender and receiver interpretation, and test nonidentical internal versus ISO codes. For missing confirmation compare original message and receiver log before a resend.

For SAP Warehouse Robotics, check Monitor Robots integration-specific view, enabled robot, charging state, open work, mission assignment, source/destination and exception classification. A source-bin error can involve missing HU or a failed pickup. A destination error may involve inability to unload. Verify physical location and controls-team evidence. Resolving an exception can restart real movement. Route any equipment-related resolution through the approved operational procedure.

## Transportation and intercompany (ASR2025, INTERCOMP)

For Advanced Shipping and Receiving, trace freight order and stops across gate arrival, delivery assignments, loading/unloading and completion. One freight order may cover multiple warehouses or both inbound and outbound activities. Match vehicle visit, stage, logistical location and document at each stop. Check distribution, status exchange and next eligible processing step. Differentiate freight-order-driven execution from traditional TU processing. Verify decentralized support with the exact release.

For advanced intercompany stock transfers, trace the value chain rather than assuming one ordinary STO: intercompany PO, supplying delivery, EWM execution, GI to stock in transit, receiving leg, receipts and corresponding intercompany billing/invoice verification. Use Monitor Value Chains where provided. Compare stock quantities and ownership at each movement and identify the first missing business event. Involve MM/SD/FI for unresolved accounting or settlement issues.

## Transit warehousing (TRANSIT, TRANSITDIFF)

Legacy EWM transit warehousing deals with cargo passing through a transportation chain. Verify actual support in the installed edition. TM freight orders/bookings can supply cargo and HU information to EWM to build deliveries and TUs. Trace request, cargo/HU identity, receipt, temporary storage, floor checks, loading and continuation. Its documented execution differs from standard warehousing: WT creation at transit or TU level, cargo-based destination determination, and different inventory handling. Avoid assuming standard ODO picking, waves or POSC apply. Dangerous-goods attributes may be carried on document items. Keep compliance and physical disposition under site controls.
