# LW01 MFS Reference & Troubleshooting Playbook

> **Training / Reference Only** — Derived from the LW01 MFS configuration checkpoint and handoff documents (A4H client 100, warehouse LW01). This guide is **not** proof of the current live state of any SAP system and **never** authorizes modifying SAP, starting channels, confirming warehouse tasks, retrying queues, or releasing transports.

## 1. LW01 Topology (Reference Configuration)

| Layer | Object | Key / Bin | Role |
|---|---|---|---|
| Receiving | Storage type `MGR1` | Bin `MFGR01` | Inbound goods receipt origin |
| Conveyor | Storage type `MCV1` (role `J`) | `MFCPIN`, `MFCPDEC`, `MFCPOUT`, `MFCPERR` | Conveyor communication point bins |
| Final storage | Storage type `MST1` | Bin `MFST01` | Target putaway bin (EURO pallet / STD) |
| Clarification | Storage type `MCL1` | Bin `MFCL01` | Exception / clarification destination |
| PLC (Movement) | `MFPLC1` | Interface `C`, ID `EWM1`, WPT `3090`/`3091`/`3092` | Movement PLC (keep stopped unless approved) |
| PLC (Heartbeat) | `MFLIFE` | `EWMTEST`, `LIFE` only, `/SCWM/S_MFS_TELECORE` | Isolated heartbeat channel (64 logical chars) |

### Communication Points (CPs)

| CP | Type | Group | Bin | Clarification Target |
|---|---|---|---|---|
| `CPIN` | `MI` (ID point) | `MIN1` | `MFCPIN` | `CPDEC` |
| `CPDEC` | `MD` (Decision point) | `MDEC` | `MFCPDEC` | `CPERR` |
| `CPOUT` | `MO` (Outlet) | `MOUT` | `MFCPOUT` | — |
| `CPERR` | `ME` (Error / Clarification) | `MERR` | `MFCPERR` | `MCL1 / MFCL01` (`WPT 3091`) |

### Conveyor Segments

| Segment | Route | Capacity | Notes |
|---|---|---|---|
| `MFS01` | `CPIN → CPDEC` | 1 | Verify exact endpoint links and capacity in display mode |
| `MFS02` | `CPDEC → CPOUT` | 1 | Verify decision-to-outlet link in display mode |
| `MFS03` | `CPDEC → CPERR` | 1 | Exception route to clarification point |

### Warehouse Process Types (WPTs)

- `1090`: Inbound putaway (`PTWY`, category `1`, source `MGR1/MFGR01`)
- `3090`: MFS entry move (`MFGR01 → MFCPIN`, no immediate confirmation)
- `3091`: Clarification move (`CPERR → MCL1/MFCL01`)
- `3092`: Conveyor leg moves (`MFCPIN → MFCPDEC`, `MFCPDEC → MFCPOUT`)

## 2. Telegram Types & Handshake Semantics

| Type | Direction | Meaning |
|---|---|---|
| `WT` | EWM → PLC | Outbound warehouse task dispatch request |
| `ACK` | Bidirectional (`R`/`A`) | Communication-layer handshake acknowledgement **only** |
| `WTCO` | PLC → EWM | Warehouse task movement confirmation (**business confirmation**) |
| `LIFE` | Bidirectional (`R`/`A`) | Heartbeat / liveness check (category `K`, 30 s interval in MFLIFE) |
| `SCAN` | PLC → EWM | Identification point scan (maps to `/SCWM/S_MFS_TELETOTAL` on `MFPLC1`) |

### Critical Distinction: Communication `ACK` vs Business Confirmation (`WTCO`)

- A communication **`ACK`** (handshake `R`/`A` with matching sender, receiver, type, and sequence) proves **only** that the peer received the frame on the wire. It does **not** confirm physical movement, HU arrival, or stock posting.
- A business confirmation (**`WTCO`** / WT confirmation) confirms the warehouse task in SAP and moves stock.
- An empty linked Telegram view on a WT means the current selection returned no rows; it does **not** by itself prove whether the task failed serialization, was never eligible, had a stopped channel, or had logs cleared/filtered.

## 3. Queue Statuses (`C` vs `E`) & `/SCWM/MFS_PROCESS_TELE_Q`

- Single-character status meanings are domain-specific. In the verified A4H/100 LW01 **incoming telegram buffer TQ status value help**, C was Error and E was Retry. Neither is proof of task completion. Check the exact current direction and value-help label before interpreting.
- **`/SCWM/MFS_PROCESS_TELE_Q`**: standard recovery function module; exact scoped retry flag and owner authorization are required. Never mass retry or delete queue entries as diagnosis.

## 4. Action Determination & Converter Diagnostics

- **Action determination**: Determined by warehouse + CP type + telegram type (example reference in LW01: `LW01 / MI / SCAN` → action `05` / `/SCWM/MFSACT_SP`). Verify the active customizing entry in display mode (`SPRO`).
- **Known historical training reference (ST22 / SE37)**: Earlier checkpoint ST22 showed `CALL_FUNCTION_CONFLICT_TYPE` in `/SCWM/MFS_SEND` calling `/SCWM/MFS_MOVETELETOTAL2STR` (`EV_TELEGRAM` active `/SCWM/S_MFS_TELETOTAL` vs caller `LV_TELEGRAM_RAW` `/SCWM/DE_MFSTELE`, version 00001). Always compare timestamps and user/client before linking any ST22 dump to a specific warehouse task. Never edit standard ABAP or take over another user's repair.

## 5. Display-Only Diagnostic Checklist

1. Confirm exact system, client, warehouse, WT, WO, HU, and timestamp in `/SCWM/MON`.
2. Check **Communication Channel** status (`PLC`, `CommChannl`, `Stop` column aligned to the exact row).
3. Check **Outgoing** and **Incoming Telegram Buffers** and the **Telegram Log** with matching filters and time zone.
4. Check **`SLG1`** (object `WME`, subobject `MFS`) for the exact telegram/sequence/WT time window.
5. Check **`ST22`** filtered by exact user, client, and date for `CALL_FUNCTION_CONFLICT_TYPE` or other runtime errors.
6. Check **`SE37`** (display only) if verifying function module interfaces.
7. Check **`SPRO`** (display only) for CP, segment, WPT, and action determination mappings.

## 6. Final normal RF putaway and trace troubleshooting

- A confirmed conveyor leg and a final open putaway task can coexist. Check the exact warehouse order/task and queue in /SCWM/MON. For a manual RF task, compare resource group and allowed queues (/SCWM/QSEQ), plus the queue's operating environment (/SCWM/T346). Do not reconfigure shared queues on the basis of a single error.
- If RF returns “Suitable warehouse orders were not found”, use the exact WO/WT and resource readback; the message alone does not prove any specific cause.
- If RF returns “Parameter value must be ' ' or 'X'”, do not guess the barcode field is a flag. Preserve the exact error and use a scoped, authorized runtime trace to identify the validating caller and parameter.
- ST12 trace activation, stopped capture, collection and analyzed call hierarchy are distinct stages. Preserve the captured file, collect only the exact user/request/time/comment, inspect the ABAP hierarchy, and stop if access fails. Do not invent trace results or change standard code.
