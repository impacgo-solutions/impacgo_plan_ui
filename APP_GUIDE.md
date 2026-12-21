# Impacgo Plan: screen-by-screen guide

How to read this guide

* **Cards** are the four numbers at the top of a screen.
* **Tabs** are the sub-screens under the cards.
* **Fields** are the columns of a tab's table. Every tab also has search, filters, Export CSV and a record dialog (details, timeline, comments, attachments, audit log).
* **Also in form and details** means the field is not a column; you see it when you open or edit a record.
* **Read only** means the data belongs to Make, Chain, Retail, HRMS or Finance and Plan does not edit it.
* A tab that Plan owns also has **Add**, **Edit** and **Delete**.
* All numbers are demo data. Names of items, suppliers, warehouses, work centres and shifts come from the ERP demo master.

The sidebar has 14 screens in 5 groups: Workspace · Planning (7) · Control (3) · Integration (1) · System (2). These are the mandatory screens; the other 11 screens from the earlier design are not in the app.

---

## 1. Workspace
The planner's home page.
**Cards (8):** Open material shortages · Approvals waiting · Overloaded work centres · Forecast accuracy · Late work orders · Late purchase orders · Plans awaiting release · Master-data blockers. Each card opens the screen behind it.
**Panels:**
* **Plan-to-Produce**: 8 steps (Demand, Forecast, MPS, MRP, Capacity, Procure, Schedule, Release) with a count; click a step to open it.
* **Waiting for your decision**: pending approvals with approve and reject buttons.
* **Critical material shortages**: the open shortages.
* **Plan health**: forecast accuracy, capacity used, POs on time, healthy stock, and the integration status.
* **Coming up**: the next calendar events.

---

## 2. Demand Planning
**Cards (4):** Confirmed demand signals · Forecasts awaiting approval · Average forecast accuracy · Active forecast models.
**Tabs**
1. **Demand Signals**: Signal ID, Source (Sales Order, Retail POS, Chain Store, Distributor, Project, Manual), Reference, Item, Customer / Location, Quantity, Due date, Priority, Status.
   Also in form and details: UoM, Confirmed / Tentative, Sales order line no., Plant, Created by.
2. **Forecasts**: Forecast ID, Item, Period, Model, Forecast qty, Actual (last month), Confidence, Status.
   Also: Override qty, Override reason, Approved by, Approved at, Plant / Store, Version.
3. **Forecast Models**: Model ID, Model, Type, Used for, Accuracy, Status.
   Also: Parameters, Last trained, Items covered, Horizon.
4. **Seasonality**: Profile ID, Item, Season, Seasonal index, Peak month, Status.
   Also: Monthly indices (Jan to Dec), Applies to.
5. **Forecast Accuracy**: Record ID, Item, Period, Forecast, Actual, Bias, Accuracy, Status.
   Also: MAPE, Tracking signal, Model used.
6. **Demand Netting** *(new)*: ID, Item, Period, Forecast, Confirmed orders, Consumed forecast, Net demand (calculated), Consumption rule, Status.
7. **Promotions & Events** *(new)*: Event ID, Promotion, Item / Group, Start, End, Uplift %, Channel, Status.

---

## 3. MRP (Material Requirement Planning)
Top-right button: **Run MRP**.
**Cards (4):** Open material shortages · Purchase suggestions to approve · Production orders to approve · Last run.
**Tabs**
1. **Material Shortages**: Shortage ID, Item, Required, Available, Shortfall, Needed by, Status.
   Also: On order, MRP run, Pegged to, Preferred supplier, Lead time, Action.
2. **Planned Purchases**: Suggestion ID, Item, Qty, Suggested vendor, Est. cost, Required by, Status.
   Also: Order-by date, UoM, Lot-size rule, MOQ, Rate source, PR number.
3. **Planned Production**: Suggestion ID, Item, Qty, Due date, Work centre, Work order, Status.
   Also: BOM version, Routing, Start date, Component availability.
4. **Planned Transfers**: Suggestion ID, Item, Qty, From, To, Required by, Status.
   Also: Transfer no., In-transit qty.
5. **MRP Runs**: Run ID, Run date, Planning horizon, Mode, Items planned, Shortages found, Run by, Status.
   Also: Plant, Demand source set, Duration, Parameter snapshot, Error log.
6. **Planned Orders** *(new)*: Order ID, Type (Buy, Make, Move), Item, Qty, Start, Due, Fence zone (Frozen, Slushy, Liquid), Status; Pegging in details. Action: Firm.
7. **Action Messages** *(new)*: Message ID, Item, Document, Message (Expedite, De-expedite, Cancel, Reschedule in, Reschedule out), Current date, Proposed date, Status; Reason in details. Action: Mark Done.

---

## 4. Master Schedule (MPS)
**Cards (4):** Awaiting approval · Firmed plans · Released to Make · Periods short on ATP.
**Tabs**
1. **Master Schedule**: Plan ID, Item, Period, Forecast demand, Customer orders, MPS qty, Status.
   Also: Projected on-hand, Safety stock, Firm / Planned, Make plan no., Plant.
2. **Available to Promise**: Line, Item, Period, On hand, Scheduled receipts, MPS supply, Committed orders, Available to promise, Status.
   Also: Cumulative ATP, Promise date.
3. **Rough-cut Capacity** *(new)*: Line ID, Period, Work centre, MPS load hrs, Available hrs, Variance (calculated), Status (calculated).
4. **Time Fences** *(new)*: Fence ID, Item / Group, Demand fence, Planning fence, Frozen horizon (all in days), Status.

---

## 5. Capacity Planning
**Cards (4):** Overall utilisation · Overloaded work centres · Near capacity · Workforce gaps (HRMS).
**Tabs**
1. **Overview**: bars of planned vs available hours per work centre, with the 85% and 90% thresholds.
2. **Work Centers**: ID, Work centre, Plant, Available hrs / week, Planned hrs / week, Free hrs, Load, Status.
   Also: Efficiency %, Machines, Calendar, Setup time, Cost rate per hour.
3. **Machines**: Machine ID, Machine, Work centre, Available hrs / week, Planned hrs / week, Utilization, Status.
   Also: Maintenance due, Downtime hrs (30 days), OEE.
4. **Workforce**: Plan ID, Resource / skill, Work centre, Required, Available (HRMS), Gap, Status.
   Also: Shift, Period, HRMS job-opening no.
5. **Shifts**: Shift ID, Shift, Plant, Hours / day, Working days, Headcount, Source, Status.
   Also: Start, End, Break minutes, Overtime limit.
6. **Load Leveling** *(new)*: Suggestion ID, Work centre, Week, Load, Suggested move, Effect on utilisation, Status. Action: Apply.
7. **Maintenance** *(new)*: Window ID, Machine, Start, End, Type (Planned, Breakdown), Capacity lost hrs, Orders affected, Status.

---

## 6. Inventory Planning
**Cards (4):** Below safety stock · At or below reorder point · Excess stock · Replenishments to action.
**Tabs**
1. **Policies**: Policy ID, Item, ABC, Policy, On hand (Chain), Safety stock, Reorder point, Max qty, Lead time, Days of cover, Stock status, Avg daily usage.
   Also: Lot-size rule, MOQ, Order multiple, Service-level target, Review period, XYZ class.
2. **Replenishment**: Line ID, Location, Type, Item, On hand, Min, Max, Suggested qty, Supply from, Status.
   Also: In transit, Reserved, Last sale date, Transfer no.
3. **Stock Position** *(new, read only)*: Line ID, Item, Warehouse, On hand, Reserved, In transit, Quarantine, Available (calculated).
4. **Excess & Obsolete** *(new)*: Line ID, Item, On hand, Days of cover, Last movement, Value, Recommended action (Stop buying, Transfer, Scrap, Hold), Status.
5. **ABC / XYZ** *(new)*: Line ID, Item, Annual usage value, ABC, Demand variability, XYZ, Recommended policy.

---

## 7. Procurement Planning
Top-right button: **Planned purchases**.
**Cards (4):** Vendors in plan · Open purchase orders · Delayed deliveries · Requisitions sent to Chain.
**Tabs**
1. **Vendor Plan**: Vendor ID, Vendor, Category, Planned orders, Lead time, On-time delivery, Rating, Tier.
   Also: Planned spend, Capacity limit, Preferred for items.
2. **Open POs** (read only): PO no., Vendor, Item, Qty, Received, Promised date, Delay (days), Status. Action: Expedite with Vendor.
   Also: Need-by date, Covers shortage, Expedite flag, Last follow-up.
3. **Requisitions** *(new)*: PR no., Item, Qty, Required by, Vendor, Plan source, Chain status (Draft, Approved, Converted, Rejected), PO no.
4. **Expedite Board** *(new)*: Line ID, PO no., Item, Promised, Needed by, Gap days (calculated), Action (Call vendor, Re-date, Alternate source), Owner, Status.
5. **Sourcing** *(new)*: Line ID, Item, Supplier, Priority, Lead time, Rate, MOQ, Split %.

---

## 8. Scheduling
**Cards (4):** Operations scheduled · In progress · Delayed operations · Weeks published.
**Tabs**
1. **Gantt Board**: work centres down the side, days across. Drag an operation to another day to move it. A day with more than two operations is marked as a conflict.
2. **Daily**: Slot, Date, Work order, Item, Work centre, Qty, Shift, Status.
   Also: Start time, End time, Operation, Machine, Setup, Operator count.
3. **Weekly**: Plan ID, Week, Work orders, Total qty, Work centres, Status.
4. **Monthly**: Plan ID, Month, Planned work orders, Planned qty, Capacity utilization, Status.
5. **Unscheduled** *(new)*: Line ID, Work order, Item, Qty, Due, Priority, Reason, Status.

---

## 9. Exceptions
**Cards (4):** Open exceptions · High severity · Medium severity · Resolved.
**One tab, Exceptions:** Exception ID, Type, Entity, Detail, Severity, Owner, Raised, Status.
Also: Due date, Resolution note, Linked document, SLA breach, Auto-raised by rule.

---

## 10. Approvals
**Cards (4):** Waiting for a decision · Request types · Approved plans · Rejected.
**Tabs:** **Pending** (forecasts, MPS plans, replenishments, scenarios, purchase, production and transfer suggestions, each with approve and reject) · **History** (what was decided). Columns: Type, Request, Reference, Status.

---

## 11. Release Tracker
**Cards (4):** Plans released to Make · Work orders open · Delayed work orders · Blocked in release queue.
**Tabs** (all read only except the release actions)
1. **Production Plans**: ID, Plan no., MPS source, Items, Qty, Make status (Draft, Submitted, Approved, Released, Failed), Work orders created; Released by, Released at, Error in details. Action: Release to Make.
2. **Work Orders**: ID, WO no., Item, Qty planned, Qty completed, Scrap, Start, Due, Work centre, Delay days, Plan vs actual, Status.
3. **PRs & POs**: ID, Type (PR or PO), Document no., Item, Qty, Vendor, Approval, Promised, Received, Late.
4. **Transfers**: ID, TR no., Item, Qty, From, To, Status (Requested, Approved, Dispatched, Received).
5. **Release Queue**: Queue ID, Item, Document type, Planned date, Approver, Blocker, Status (Ready, Blocked, Released). Action: Release.

---

## 12. Integration Hub
**Cards (4):** Delivery success rate · Retrying or failed · Dead-letter events · Reconciliation exceptions.
**Tabs**
1. **Overview**: a card per connected system (Make, Chain, Finance, HRMS, Sales / CRM, Retail, Reporting) with its role, how it connects, and counts in and out; then the Integration rules.
2. **Event Monitor**: Event ID, Event, Direction, Source, Target, Document, Attempts, Time, Status, Endpoint, Idempotency key, Correlation ID, Error. Actions: retry.
3. **Data Contracts**: Contract ID, Integration name, Source, Target, Business purpose, Trigger, API / Event, Mapping, Workflow, Business rule, Accounting impact, Inventory impact, Security, Idempotency, Retry, Audit, Reconciliation, Reports, Owner, SLA, Status.
4. **Reconciliation**: Recon ID, Reconciliation, Document, Compared against, Plan, Actual, Variance, Owner, Status.
5. **Connections** *(new)*: Connection ID, System, Base URL, Auth type, Key status, Tenant, Last success, Status; Rate limit in details. Action: Test Connection (simulated).
6. **Sync Jobs** *(new)*: Job ID, Job, Schedule, Last run, Records read, Next run, Status; Cursor in details.

---

## 13. Planning Settings
Buttons: Discard changes · Save Settings. Five groups (click to open):
1. **Planning parameters**: Planning horizon, Frozen fence, Slushy fence, Default forecast model, Forecast time bucket, Lot-sizing rule, Safety stock method.
2. **Calendar, fences & numbering** *(new)*: Planning time bucket, Demand time fence, Planning time fence, Service-level target, Working calendar, Plan currency, Document numbering.
3. **Capacity & accuracy thresholds**: Near-capacity warning, Overload threshold, Low forecast accuracy.
4. **MRP & approvals**: Automatic MRP run, Net-change runs, Include approved forecasts in MRP, Consume forecast against sales orders, Publish approved plans automatically, Purchase approval threshold, Late-delivery exception after.
5. **Integration**: switches to receive demand from Sales / CRM, receive store demand from Retail, exchange stock and PO data with Chain, exchange orders and progress with Make, read shifts and leave from HRMS, share plan cost summary with Finance; Retry attempts before dead letter; Retry back-off.

---

## 14. Administration
**Tabs**
1. **Roles & Permissions**: a grid of roles by screen group with Full access, View only or No access.
2. **Users**: User ID, Name, Work email, Role, Plant, Last sign-in, Status.
3. **Workflows**: Workflow ID, Applies to, Approval chain, Threshold (₹), Decision SLA (hrs), Status.
4. **Companies**: Company ID, Legal entity, Country, Base currency, Plants, Status.
5. **Plants**: Plant ID, Plant, Company, Location, Work centres, Status.
6. **Audit Log** (read only): Timestamp, Actor, Action, Record, Module, IP address.
7. **Notification Rules** *(new)*: Rule ID, Trigger, Channel (In-app, Email, both), Recipients, Threshold, Status.

---

## Top bar and shell (on every screen)
* Search box across every record in the app.
* Company and plant switcher in the sidebar.
* Notifications bell and approvals inbox shortcut.
* Dark mode toggle.
* User menu with Log out.
