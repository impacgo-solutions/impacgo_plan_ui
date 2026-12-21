# Impacgo Plan: alignment with the ERP suite

Checked against the Make, Chain, Retail, HRMS and Finance sources (Make's
`APPLICATION_ARCHITECTURE_AND_GAP_ANALYSIS.md` and the module code). The Plan app is still a
front-end demo with no backend: every call below is **simulated**; the table says where it would land.

## Where each Plan flow lands (`lib/data/erp_map.dart`)

| Plan flow | Module | Real endpoint / mechanism |
|---|---|---|
| Firm MPS / release plan | Make | `POST /api/mfg/production-plans`, then `submit`, `approve`, `POST .../{id}/create-work-orders` |
| Publish schedule | Make | `POST /api/mfg/work-orders/{id}/schedule` |
| Read work orders, downtime, BOMs, routings, work centres, items | Make | `GET /api/mfg/work-orders`, `/downtime`, `/boms`, `/routings`, `/work-centers`, `/items` |
| Read sales orders | Make (Chain documents) | `GET /api/mfg/sales-orders` |
| Purchase requisition | Chain | `PUT /data/docs/PR/{number}`, then `POST .../approve` |
| Stock transfer / replenishment | Chain | `POST /data/stock/transfers`, then `approve`, `dispatch`, `receive` |
| Expedite a PO | Chain | `PUT /data/docs/PO/{number}` (Chain has no dedicated expedite endpoint) |
| Store sales and stock | Retail gateway | `GET /api/v1/gateway/stock/movements`, `/sales/summary`, `/stock`, `/stores`; headers `X-API-Key` + `X-Tenant`; scopes `stock:read`, `sales:read` |
| Shifts and attendance | HRMS | `GET /api/shifts`, `/api/shifts/current-assignments`; shared tables `hcm_*` |
| Hiring need | HRMS | `POST /api/job-openings` |
| Budgets | Finance | `GET /api/fin/budgets`, `/api/fin/budgets/ledger-lines` (read only) |

## Master data now used (from Make's demo seed, `backend/app/seed_demo.py`)

Items `RM-1001..1012`, `SA-2001..2003`, `FG-4001..4003`; suppliers `SUP-01..04`, `SUP-JW1/2`;
warehouses `WH-FG`, `WH-STR`, `WH-STR2`; work centres `WC-01..06`; machines `MC-001..007`
(`MC-008` is inactive in Make); shifts `SH-A`, `SH-B`.

## Not confirmed from the ERP (still placeholders)

* Company and plant names (a plant is a `core_branches` row; names live in the database).
* Retail store names (the Retail gateway lists them: `GET /api/v1/gateway/stores`).
* Finished-goods on-hand, forecasts, demand, MPS and all transaction numbers (SO-, PO-, WO-, GRN-).
* Plan users and roles.

## Gaps in the ERP itself that affect Plan

* No event bus or webhooks (gap I-10): Plan keeps its own outbox.
* Make and Chain keep stock in different tables (gap I-3): on-hand can differ.
* Make already has production plans, MRP and a capacity check: Plan should feed it, not duplicate it.
* One login per module (HRMS and Make share a token; Chain has its own).
