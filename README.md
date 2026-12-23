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
| Workspace | Plan-to-Produce flow, decisions waiting, material shortages, plan health, coming up |
| Demand Planning | Demand Signals, Forecasts, Forecast Models, Seasonality, Forecast Accuracy, Demand Netting, Promotions & Events |
| MRP | Material Shortages, Planned Purchases, Planned Production, Planned Transfers, MRP Runs, Planned Orders, Action Messages (+ Run MRP) |
| Master Schedule | Master Schedule, Available to Promise, Rough-cut Capacity, Time Fences |
| Capacity Planning | Overview, Work Centers, Machines, Workforce, Shifts, Load Leveling, Maintenance |
| Inventory Planning | Policies, Replenishment, Stock Position, Excess & Obsolete, ABC / XYZ |
| Procurement Planning | Vendor Plan, Open POs, Requisitions, Expedite Board, Sourcing |
| Scheduling | Gantt Board, Daily, Weekly, Monthly, Unscheduled |
| Exceptions | Exceptions |
| Approvals | Pending, History |
| Release Tracker | Production Plans, Work Orders, PRs & POs, Transfers, Release Queue |
| Integration Hub | Overview, Event Monitor, Data Contracts, Reconciliation, Connections, Sync Jobs |
| Planning Settings | Planning parameters; Calendar, fences & numbering; Capacity & accuracy thresholds; MRP & approvals; Integration |
| Administration | Roles & Permissions, Users, Workflows, Companies, Plants, Audit Log, Notification Rules |

Every list opens a record dialog (Overview, Timeline, Attachments, Comments, Audit Log) and has
search, filters, sorting, pagination, add / edit / delete and CSV export.

## Integration rules (Integration Master Blueprint)

Plan never posts to Finance. The ERP has no event bus yet, so Plan keeps its own outbox and calls
each module's API (Make, Chain, HRMS) with an idempotency key and a correlation ID. Failed deliveries
retry with back-off, then move to Dead Letter, and can be retried from the Event Monitor. In this demo
the calls are simulated; there is no backend.

## Code map

- `lib/core`, `lib/widgets` : HRMS theme and shared widgets
- `lib/data` : `plan_core` (field / entity schema), `plan_entities` (entities and workflows),
  `plan_seed` (demo data), `plan_store` (state, audit, events)
- `lib/widgets/plan` : generic table, form and record dialog generated from the schema
- `lib/shell` : sidebar, top bar, search, notifications
- `lib/screens` : one file per sidebar item
- `test` : layout sweep (5 widths, every screen / tab / dialog) and workflow tests

## Roles and sign-in

Sign in with the work email of anyone on Administration > Users to use the app with that person's role. Any other email signs in as the demo administrator. A switched-off account is refused. Roles hide screens (N), allow viewing only (V), editing (E) or approving (A). This runs in the browser only: no password is checked or stored, so it is not real security.
