# Impacgo Plan (Flutter web)

Supply and demand planning for the Impacgo ERP suite. The UI is built on the HRMS design system
(Inter, colours, sidebar, top bar, tables, dialogs, tabs, toasts, dark mode).

## Run

```powershell
flutter pub get
flutter run -d chrome          # development
flutter build web --release    # output in build/web
```

Sign in with any email and password (the demo has no identity service behind it).

## Screens

| Sidebar | Sub-screens (tabs) |
|---|---|
| Workspace | Plan-to-Produce flow, approvals, shortages, plan health, upcoming events |
| Demand Planning | Demand Signals, Forecasts, Forecast Models, Seasonality, Forecast Accuracy |
| MRP | Material Shortages, Planned Purchases, Planned Production, Planned Transfers, MRP Runs (+ Run MRP) |
| Master Schedule | Master Schedule, Available to Promise |
| Capacity Planning | Overview, Work Centers, Machines, Workforce (HRMS), Shifts |
| Inventory Planning | Policies, Replenishment |
| Procurement Planning | Vendor Plan, Open POs |
| Scheduling | Timeline, Daily, Weekly, Monthly |
| Planning Calendar | Month, Events |
| S&OP | Scenarios, S&OP Cycle |
| Exceptions | Exceptions |
| Approvals | Pending, History |
| Reports & Analytics | 6 charts + vendor on-time, each with CSV export |
| Integration Hub | Overview, Event Monitor, Data Contracts, Reconciliation |
| Planning Settings | Planning parameters, Capacity thresholds, MRP & approvals, Integration |
| Administration | Roles & Permissions, Users, Workflows, Companies, Plants, Audit Log |

Every list opens a record dialog (Overview, Timeline, Attachments, Comments, Audit Log) and has
search, filters, sorting, pagination, add / edit / delete and CSV export.

## Integration rules (Integration Master Blueprint)

Plan never posts to Finance. Approved plans publish events (PlannedOrderReleased, MPSReleased,
PurchaseRequisitionCreated, TransferRequested, ForecastApproved, WorkforceRequestRaised ...) to Make,
Chain, HRMS and Reporting; each event moves Processing -> Success, or Retry Pending / Failed /
Dead Letter / Reconciliation Required, and can be retried from the Event Monitor.

## Code map

- `lib/core`, `lib/widgets` : HRMS theme and shared widgets
- `lib/data` : `plan_core` (field / entity schema), `plan_entities` (34 entities and workflows),
  `plan_seed` (demo data), `plan_store` (state, audit, events)
- `lib/widgets/plan` : generic table, form and record dialog generated from the schema
- `lib/shell` : sidebar, top bar, search, notifications
- `lib/screens` : one file per sidebar item
- `test` : layout sweep (5 widths, every screen / tab / dialog) and workflow tests
