# Impacgo Plan: screens, subscreens and fields

> **Status: built.** Every screen, tab and field below is in the app. Rows marked [add] are on the form and the record detail (the table shows the main columns so it stays readable); [new] tabs and screens are in the sidebar. Values are demo data; calls to Make, Chain, Retail, HRMS and Finance are simulated.

Legend: **[built]** exists in the app today (fields taken from the code) · **[add]** field missing on a built tab ·
**[new]** screen or tab that does not exist yet. Source column: where the value really comes from in the ERP
(`Make` = /api/mfg, `Chain` = /data, `Retail` = /api/v1/gateway, `HRMS`, `Fin` = /api/fin, `Plan` = plan_* tables).
Every list tab also needs: search, filters, export CSV, row detail dialog, add/edit/delete where Plan owns the record,
status badge, audit trail. Items, suppliers, warehouses, BOMs are read-only in Plan (owned by Chain/Make).

---------------------------------------------------------------------------------------------------------

## 1. Workspace [built]
Cards: Open material shortages, Approvals waiting, Overloaded work centres, Forecast accuracy.
Panels: Plan-to-Produce (8 steps with counts), Waiting for your decision, Critical material shortages, Plan health, Coming up.
**[add]** Late work orders (Make), Late POs (Chain), Plans awaiting release, Master-data blockers (count), Failed integrations.

## 2. Demand Planning [built]
| Tab | Fields |
|---|---|
| Demand Signals | Signal ID, Source (Sales Order / Retail POS / Chain Store / Distributor / Project / Manual), Reference, Item code, Item name, Customer/Location, Quantity, Due date, Priority, Status. **[add]** UoM, Confirmed/Tentative flag, Sales order line no., Plant, Created by |
| Forecast Models | Model ID, Model, Type, Used for, Accuracy, Status. **[add]** Parameters (window, alpha/season length), Last trained, Items covered, Horizon |
| Sales Forecasts | Forecast ID, Item code, Item name, Period, Model, Forecast qty, Actual (last month), Confidence, Status. **[add]** Override qty, Override reason, Approved by/at, Plant/Store, Version |
| Seasonal Profiles | Profile ID, Item, Season, Seasonal index, Peak month, Status. **[add]** 12 monthly indices, Applies to (item/group) |
| Forecast Accuracy | Record ID, Item, Period, Forecast, Actual, Bias, Accuracy, Status. **[add]** MAPE, Tracking signal, Model used |
| **[new]** Demand Netting | Item, Period, Forecast, Confirmed orders, Consumed forecast, Net demand, Consumption rule (forward/backward window) |
| **[new]** Promotions & Events | Event ID, Name, Item/Group, Start, End, Uplift %, Channel, Status |

## 3. MRP [built]
| Tab | Fields |
|---|---|
| MRP Runs | Run ID, Run date, Planning horizon, Mode (regenerative/net-change), Items planned, Shortages found, Run by, Status. **[add]** Plant, Demand source set, Duration, Parameters snapshot, Error log |
| Material Shortages | Shortage ID, Item, Required, Available, On order, Shortfall, Needed by, MRP run, Status. **[add]** Pegged to (SO/WO/Plan), Preferred supplier, Lead time, Action (PR/Transfer/Expedite) |
| Suggested Purchase Orders | Suggestion ID, Item code, Item name, Qty, Suggested vendor, Est. cost, Required by, Status. **[add]** Order-by date, UoM, Lot-size rule, MOQ, Rate source, PR number (after release) |
| Suggested Manufacturing Orders | Suggestion ID, Item, Qty, Due date, Work centre, Work order, Status. **[add]** BOM version, Routing, Start date, Component availability |
| Suggested Stock Transfers | Suggestion ID, Item, Qty, From, To, Required by, Status. **[add]** Transfer no. (Chain TR), In-transit qty |
| **[new]** Planned Orders (all types) | Order ID, Type (Buy/Make/Move), Item, Qty, Start, Due, Firm flag, Fence zone (frozen/slushy/liquid), Pegging, Status |
| **[new]** Action Messages | Item, Document, Message (Expedite / De-expedite / Cancel / Reschedule in / out), Current date, Proposed date, Reason |

## 4. Master Schedule [built]
| Tab | Fields |
|---|---|
| Master Production Schedule | Plan ID, Item, Period, Forecast demand, Customer orders, MPS qty, Status. **[add]** Projected on-hand, Safety stock, Firm/Planned flag, Make plan no. (after release), Plant |
| Available-to-Promise | Line, Item, Period, On hand, Scheduled receipts, MPS supply, Committed orders, ATP, Status. **[add]** Cumulative ATP, Promise date |
| **[new]** Rough-cut Capacity | Period, Work centre, MPS load hours, Available hours, Variance, Status |
| **[new]** Time Fences | Item/group, Demand fence (days), Planning fence (days), Frozen horizon |

## 5. Capacity Planning [built]
| Tab | Fields |
|---|---|
| Overview | Load by work centre chart (planned vs available, thresholds from Settings) |
| Work Centers | Work centre ID, Work centre, Plant, Available hrs/week, Planned hrs/week, Free hrs, Load, Status. **[add]** Efficiency %, Machines count, Calendar, Setup time, Cost rate/hr |
| Machines | Machine ID, Machine, Work centre, Available hrs/week, Planned hrs/week, Utilization, Status. **[add]** Maintenance due, Downtime hrs (last 30 d), OEE |
| Workforce | Plan ID, Resource/skill, Work centre, Required, Available (HRMS), Gap, Status. **[add]** Shift, Period, Request raised (HRMS job opening no.) |
| Shifts | Shift ID, Shift, Plant, Hours/day, Working days, Headcount, Source. **[add]** Start, End, Break minutes, Overtime limit |
| **[new]** Load Leveling | Work centre, Week, Load, Suggested move (order, from week, to week), Effect on utilisation |
| **[new]** Maintenance Windows | Window ID, Machine, Start, End, Type (planned / breakdown), Capacity lost hrs, Orders affected |

## 6. Inventory Planning [built]
| Tab | Fields |
|---|---|
| Safety Stock & Reorder Policies | Policy ID, Item, ABC, Policy, On hand (Chain), Safety stock, Reorder point, Max qty, Lead time, Days of cover, Stock status, Avg daily usage. **[add]** Lot-size rule, MOQ, Order multiple, Service level target, Review period, XYZ class |
| Warehouse & Store Replenishment | Line ID, Location, Type, Item, On hand, Min, Max, Suggested qty, Supply from, Status. **[add]** In transit, Reserved, Last sale date, Transfer no. |
| **[new]** Stock Position | Item × Warehouse: On hand, Reserved, In transit, Quarantine (WH-QC), Scrap/Reject (WH-SCR/REJ), Available |
| **[new]** Excess & Obsolete | Item, On hand, Days of cover, Last movement, Value, Recommended action (stop buying / transfer / scrap) |
| **[new]** ABC / XYZ Classification | Item, Annual usage value, ABC, Demand variability, XYZ, Recommended policy |

## 7. Procurement Planning [built]
| Tab | Fields |
|---|---|
| Vendor Planning | Vendor ID, Vendor, Category, Planned orders, Lead time, On-time delivery, Rating, Tier. **[add]** Planned spend, Capacity limit, Preferred for items |
| Open PO Coverage | PO no., Vendor, Item, Qty, Received, Promised date, Delay, Status. **[add]** Need-by date, Coverage (covers which shortage), Expedite flag, Last follow-up |
| **[new]** Purchase Requisitions | PR no., Item, Qty, Required by, Vendor, Plan source, Chain status (draft / approved / converted), PO no. |
| **[new]** Expedite Board | PO, Item, Promised, Needed by, Gap days, Action (call / re-date / alternate), Owner |
| **[new]** Sourcing | Item, Supplier list with priority, Lead time, Rate, MOQ, Split % |

## 8. Scheduling [built]
| Tab | Fields |
|---|---|
| Daily Schedule | Slot, Date, Work order, Item, Work centre, Qty, Shift, Status. **[add]** Start/End time, Operation, Machine, Setup, Operator count |
| Weekly Schedule | Plan ID, Week, Work orders, Total qty, Work centres, Status |
| Monthly Schedule | Plan ID, Month, Planned work orders, Planned qty, Capacity utilization, Status |
| **[new]** Gantt Board | Work centre rows × time, drag to reschedule, conflict highlights (maps to Make `schedule/board`) |
| **[new]** Unscheduled Orders | Work order, Item, Qty, Due, Priority, Reason not scheduled |

## 9. Planning Calendar [built]
Event ID, Date, Event, Type, Source. **[add]** End date, Plant, Affects (work centre / supplier), Working-day flag; holidays from HRMS.

## 10. S&OP [built]
| Tab | Fields |
|---|---|
| What-if Scenarios | Scenario ID, Scenario, Type, Demand change %, Capacity change %, Supplier lead time (+days), Service level, Cost impact, Owner, Status. **[add]** Baseline version, Revenue impact, Inventory impact, Adopted by/at |
| S&OP Cycle | Step ID, Step, Owner, Due date, Output, Notes, Status |
| **[new]** Gap Analysis | Family, Month, Demand plan, Supply plan, Gap, Proposed resolution |
| **[new]** Meeting Pack | Agenda, decisions, actions, attendees |

## 11. Exceptions [built]
Exception ID, Type, Entity, Detail, Severity, Owner, Raised, Status. **[add]** Due date, Resolution note, Linked document, SLA breach flag, Auto-raised by rule.

## 12. Approvals [built]
Tabs: Pending, History. Fields: Request, Entity, Requested by, Amount, Current step, Decision SLA, Decision, Comment, Time.

## 13. Reports & Analytics [built]
Forecast accuracy by item, Work-centre utilisation, Demand by source, Inventory health, Planned orders by status,
Integration delivery, Vendor on-time delivery. **[add]** Service level / OTIF, Plan vs actual (production), Schedule adherence,
Stock turns, Cost outlook, Saved reports, Scheduled email.

## 14. Integration Hub [built]
| Tab | Fields |
|---|---|
| Overview | Connected systems cards (via, in / out counts, health) |
| Event Monitor | Event ID, Event, Direction, Source, Target, Document, Attempts, Time, Status, Endpoint, Idempotency key, Correlation ID, Error |
| Data Contracts | Contract ID, Name, Source, Target, Purpose, Trigger, API/Event, Mapping, Workflow, Business rule, Accounting impact, Inventory impact, Security, Idempotency, Retry, Audit, Reconciliation, Reports, Owner, SLA, Status |
| Reconciliation | Recon ID, Reconciliation, Document, Compared against, Plan, Actual, Variance, Owner, Status |
| **[new]** Connections | System, Base URL, Auth type, Key/token status, Tenant, Last success, Rate limit, Test connection |
| **[new]** Sync Jobs | Job, Schedule, Last run, Records read, Cursor / since, Next run, Status |

## 15. Planning Settings [built]
Parameters for forecasting, MRP, capacity thresholds (near 85 %, overloaded 90 %), approvals, integration.
**[add]** Planning horizon and buckets, Time-fence defaults, Lot-size defaults, Service-level targets, Working calendar, Currency, Numbering series.

## 16. Administration [built]
| Tab | Fields |
|---|---|
| Users | User ID, Name, Work email, Role, Plant, Last sign-in, Status |
| Approval Workflows | Workflow ID, Applies to, Approval chain, Threshold (₹), Decision SLA (hrs), Status |
| Companies | Company ID, Legal entity, Country, Base currency, Plants, Status |
| Plants | Plant ID, Plant, Company, Location, Work centres, Status |
| Audit Logs | Timestamp, Actor, Action, Record, Module, IP |
| **[new]** Roles & Permissions | Role, Screen, View / Create / Approve / Release / Export |
| **[new]** Notification Rules | Trigger, Channel, Recipients, Threshold |

---------------------------------------------------------------------------------------------------------

# New screens

## 17. Planning Workbench [new]
Item picker + plant. Subscreens:
* **Time-phased grid**: Period (day/week/month), Gross requirements, Scheduled receipts (PO / WO / transfer), Projected on-hand, Net requirement, Planned order receipts, Planned order releases. Colour on negative on-hand.
* **Pegging**: each demand or shortage → source (sales order, forecast, work order, parent BOM item) and each supply → document.
* **Where-used / Explosion**: BOM level, Component, Qty per, Scrap %, Required qty, Available, Shortage.
* **Item card**: Code, Name, Type, UoM, Lead time (purchase / manufacturing), Lot rule, Safety stock, Preferred supplier, BOM version, Routing, Stock by warehouse.
Source: Make items/BOMs, Chain stock, Plan tables.

## 18. Release & Execution Tracker [new]
| Tab | Fields |
|---|---|
| Production Plans | Plan no., Plan source (MPS ID), Items, Qty, Make status (draft / submitted / approved / released), Work orders created, Released by/at, Error |
| Work Orders | WO no., Item, Qty planned, Qty completed, Scrap, Start, Due, Work centre, Status, Delay days, Plan vs actual % |
| Purchase Requisitions & POs | PR no., PO no., Item, Qty, Vendor, Approval status, Promised, Received, Late flag |
| Transfers | TR no., Item, Qty, From, To, Status (requested / approved / dispatched / received) |
| Release Queue | Item, Document type, Planned date, Approver, Blocker (not approved / frozen fence / master data), Release button |
Source: Make work-orders and production-plans, Chain docs PR/PO/TR.

## 19. Master Data Readiness [new]
| Tab | Fields |
|---|---|
| Summary | Counts of items ready / blocked by reason |
| Item checks | Item, Active BOM, BOM status (draft/active), Routing, Lead time set, Preferred supplier, Unit of measure, Safety stock policy, Blocker list |
| Work centre checks | Work centre, Machines, Shift calendar, Capacity set, Cost rate |
| Supplier checks | Supplier, Lead time, Rate, Active, Approved |
| Sync status | Entity, Last read, Records, Mismatches, Chain vs Make stock difference |
Read-only; links out to Chain / Make to fix.

## 20. Supplier Planning [new]
Tabs: Scorecard (OTD %, lead-time variance, quality rejects, price variance, rating), Capacity & Commitments (planned spend, orders per month, limit), Quotes (RFQ no., item, rate, MOQ, validity), Performance trend.

## 21. Job-work Planning [new]
Tabs: Outsourced Operations (Operation, Item, Job worker SUP-JW1/2, Qty sent, Qty returned, Due, Rate), Material at Job Worker (Item, Qty, Since, Days outstanding), Job-work Capacity (Worker, Weekly capacity, Load).

## 22. Distribution Network [new]
Tabs: Stores (name, stock, cover days, weekly sales, Retail gateway), Lanes (From, To, Transit days, Cost), Transfer Plan (Item, From, To, Qty, Date, Status), Store Sell-through (Item × Store × Week).

## 23. Plan Versions [new]
Tabs: Versions (Version ID, Type, Created by, Frozen, Basis, Status), Compare (Version A vs B: demand, supply, capacity, cost deltas), Rollback log.

## 24. Cost & Budget Outlook [new]
Tabs: Cost Outlook (Period, Material, Labour, Overhead, Total, by cost centre), Budget vs Plan (Budget line, Budget, Plan, Variance; read from Fin budgets), Ledger lines (read only).
Plan never posts to Finance.

## 25. Notifications & Tasks [new]
Tabs: My tasks (Task, Source, Due, Priority, Link), Alerts (Rule, Message, Time, Read), Mentions / comments on records.

---------------------------------------------------------------------------------------------------------

## Not confirmed
* Item, supplier, warehouse, BOM and routing field names come from Make's source; exact Chain field names should be rechecked before building each.
* Whether Make's `schedule/board` returns the data needed for the Gantt tab; the Retail gateway has no write scope for transfers.
* The proposed new fields are planner requirements, not read from a running system.


---

**Update:** the app now shows only the 14 mandatory screens (Workspace, Demand, MRP, MPS, Capacity, Inventory, Procurement, Scheduling, Exceptions, Approvals, Release Tracker, Integration Hub, Planning Settings, Administration). Planning Workbench, Data Readiness, Planning Calendar, S&OP, Reports & Analytics, Tasks & Alerts, Supplier Planning, Job-work Planning, Distribution Network, Plan Versions and Cost & Budget are described above but are hidden from the app. See SCREEN_BY_SCREEN.md for the 14.
