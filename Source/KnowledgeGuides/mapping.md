# Delivery type and item mapping in SPRO

Use this for ERP delivery integration. First establish direction. For an EWM-originated document going back to ERP, inspect the outbound interface and its own determination. Never invert an incoming mapping by assumption.

## Locate the first wrong value

1. Pick one affected reference and a working comparison for the same business process. Preserve leading zeros and split items. Record actual sender business system, ERP delivery type, ERP item category per item, reference process, expected EWM category and type, actual header and item types, and message timestamp. Distinguish delivery type from sales or purchase order type.
2. For a missing document, use [interface diagnostics](technical.md) to find the original message and last successful step. For an existing document, compare the persisted values with the payload at creation time. A current customizing row alone cannot prove which rule ran then.
3. In classic IMG use SPRO → SAP Reference IMG → SCM Extended Warehouse Management → Extended Warehouse Management → Interfaces → ERP Integration → Delivery Processing. Look for “Map Document Types From ERP System To EWM”. This path comes from SAP scope 2VK. Confirm the title, direction and fields in the installed release. If a global IMG search is slow, navigate the tree after the current request returns. For cloud editions use the released configuration activity available to that tenant.
4. Read the header mapping first. Compare source business system, ERP delivery type and any additional context such as communication-chain initiator if enabled. Check both specific and blank entries and verify the actual resolution order. A warehouse supplied for investigation may be absent from the key. Identify all consumers before changing a shared row.
5. With the resolved EWM header type, inspect the item mapping under Delivery Processing. Compare sender, ERP delivery type, ERP item category, EWM document type and any differentiation attribute exposed. For returns, check “Define ERP Document Types For Differentiation Attribute” and the assigned item profile where supported. Verify the attribute derived for the affected item.
6. If types match, move to item relevance, status, actions and [WPT determination](config.md). Keep the header unchanged when the first divergence is downstream.

## Worked diagnosis

Two items share one correct inbound header. The main item has the expected EWM type but a second item fails. Compare the two incoming item categories and split references. If categories match, inspect differentiation and enhancement output. If the failing message never reached item determination, retain the earlier interface error as the first lead. Document the evidence that would disprove the suspected cause.

SAP's 2VK example changes an LR mapping from INB to IRET. The 2VL example uses a returns differentiation profile. Treat these as separate scoped examples. Neither supplies the site's desired values. When intent is unclear, ask for a sample delivery and intended outcome or the source and target types and scope.

## Change and acceptance record

| Capture | Evidence |
|---|---|
| Scope | SID/client, affected senders, warehouses and alternate processes, authorized transport |
| Before and after | Exact key including blanks, current value, requested value, dependent item rows and profiles |
| Positive case | New test document resolves the intended header and every item, then reaches the expected next status |
| Regression | Compare another sender or shared warehouse, another category, a return or split if used, and a missing-key case in test |
| Verification | Reopen saved row, confirm request contents, compare target after import, trace document flow and check duplicates |
| Recovery | Preserve prior keys and values. Track existing documents and failed messages separately from configuration rollback |

Use [configuration change controls](config.md). Keep retries separate from saving. Do not assume an existing document will redetermine after a change.

Sources [DOCMAP, ITEMKEY, DIFFKEY and DELIVERY](sources.md).
