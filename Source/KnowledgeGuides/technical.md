# Technical investigation and escalation

## Delivery or movement missing across systems

1. Establish the integration mechanism for this object and direction. Record source and target SID/client, warehouse, logical system, reference category and number, time zone and transaction timestamp. Find the last successful local event and verify whether a target document already exists under another number.
2. For qRFC read outbound **SMQ1 in the sending system** and inbound **SMQ2 in the receiving system** as applicable. The direction reverses for confirmations. Locate the earliest blocking logical unit of work (LUW) in the relevant serialized sequence. Record queue, destination, function, status, message and age. Differentiate processing or waiting from communication failure, application failure, scheduler problem or a deliberately stopped queue. A missing queue can mean successful processing or a different integration mechanism.
3. Correlate with application log, document action history, job and dump at the same time. For other mechanisms use the site's actual IDoc, web service, AIF or integration monitor. Identify the payload by business reference without exposing raw private data.
4. Verify whether the issue is missing master data, configuration, lock, authorization, communication, scheduling or custom logic. Establish the prerequisite fix and who owns it. Never delete, skip, unlock or mass-restart queues as a diagnostic. If a targeted retry is requested, verify the specific LUW has not succeeded downstream, resolve the cause, respect sequencing and check for duplicates before a single retry. Confirm both sides and any following backlog.

## Local failure triage

| Symptom | Read-only path | Boundary |
|---|---|---|
| No automatic task, print or wave | Document action log, applicable PPF schedule/start conditions and processing time, job status and spool | Manual execution may trigger real work or messages |
| WT creation failed | Document and monitor logs. Read existing SLG1 logs for correct object, time, user and identifier. Compare control item and first failed search | Enabling logs via /SCWM/ACTLOG changes system behavior. Bound any approved trace |
| Update failure or dump | Match time and transaction to ST22, SM13 and related documents where authorized | Check whether a partial result exists before repeating |
| Lock | Read business owner and object, SM12 if authorized | Never remove another user's lock to continue |
| Authorization failure | Capture message and immediate SU53 for the affected user where relevant. Include app or service and timestamp | A later check may replace evidence. No role changes implied |
| Scheduled process | SM37 status, steps, variant, job log, spool, timezone, overlapping runs | Running a job again may duplicate output |
| Fiori tile missing or OData failure | Separate launchpad role/target mapping from service routing, Gateway and backend application. Compare authorized GUI display for same key | Read /IWFND/ERROR_LOG and applicable /IWBEP/ERROR_LOG. Service activation is a configuration change |
| RF-only issue | Compare same step and user context with another approved device, profile and verification format | Do not replay physical confirmations |
| Slow monitor | Reduce scope, check maximum hits, hierarchy and layout, compare time ranges and standard versus custom nodes | Avoid broad production traces and unbounded table scans |

## Developer lookup

Prefer application displays, released APIs and CDS views for the current edition. For permitted technical inspection verify each candidate in the target DDIC using SE11 display or an approved metadata tool. These common candidates can differ across releases and contain only part of the business state.

| Domain | Lookup leads | Check |
|---|---|---|
| Warehouse tasks | `/SCWM/ORDIM_O`, `/SCWM/ORDIM_C` | Open and historical records, warehouse plus task and actual status. Do not count every history row as successful |
| Orders | `/SCWM/WHO` | Warehouse and WO, queue, status, task multiplicity |
| HU | `/SCWM/HUHDR`, `/SCWM/HUITM` | External ID versus internal GUID and nesting |
| Bins | `/SCWM/LAGP` | Warehouse and bin, storage type and block indicators |
| Stock | `/SCWM/AQUA`, `/SCWM/QUAN`, `/LIME/NQUAN` where present | Availability, attributes and physical quantity can have different keys and aggregation levels |
| Deliveries | `/SCDL/DB_PROCH_I`, `/SCDL/DB_PROCI_I`, `/SCDL/DB_PROCH_O`, `/SCDL/DB_PROCI_O` | Confirm document category, internal header/item IDs, reference links and splits |

Do not join solely on visible document numbers or external product text. Check client, warehouse, GUID conversion, validity and one-to-many cardinality. Reconcile distinct base keys and totals before and after a join. Avoid direct table writes. Validate enhancements against released extension points and actual implementation filters. For a suspected BAdI, capture input and output of a known-good versus failing example in an authorized test environment. Avoid production debugging that can hold locks or change execution.

For an interface design check the released Warehouse Order and Task API edition, service version, metadata, supported entity actions, key fields, concurrency preconditions, units, paging and error response. Treat confirmation as a business action. Use the user's authorized integration environment only. A Windows App session does not provide direct API access.

## Incident handoff

Provide the expected result, observed first divergence, minimal object references, system and client, warehouse, timestamps with zone, screen and action, message ID/number and sanitized variables, last correct document, matched queue or log, working comparison, reproducibility, impact, actions already attempted, duplicate risk, recommended owner and next discriminating read. Clearly identify pending verification.

Sources LOG, Q, QIN, GATE, API, OPS, CDS, DDIC, TABLE, TERM, PPF in [the index](sources.md).
