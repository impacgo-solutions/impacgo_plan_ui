# Impacgo Plan: detailed screen-by-screen explanation

This guide covers the 14 mandatory screens that are in the app.

Field lists in this file were read from the app's own definitions (not from memory), so they match the build.

## How to read this

| Word | Meaning |
|---|---|
| **Card** | One of the big numbers at the top of a screen. |
| **Tab** | A sub-screen under the cards. Each tab is a table. |
| **Column** | Shown in the table. |
| **Form / details only** | Not a table column. You see it when you click Add, Edit, or open a row. |
| **(calc)** | Worked out by Plan. You cannot type it. |
| **Read only** | The data belongs to Make, Chain, Retail, HRMS or Finance. Plan shows it and never changes it. |
| **Status** | A coloured badge. The allowed values are listed in brackets. |

Every table tab also has: a search box, filters, Export CSV, and a record dialog with Details, Timeline, Comments, Attachments and Audit log. Tabs where Plan owns the data have **Add**, **Edit** and **Delete**. Row actions (Approve, Release, Retry and so on) are listed under each tab.

**Who edits what.** Plan owns: forecasts, MPS, suggestions, schedules, settings. The ERP owns: items, BOMs, work centres, stock, POs, work orders, shifts, ledger. Plan reads those and suggests; Make and Chain create the real documents.

**Demo data.** Names of items, suppliers, warehouses, work centres and shifts come from the ERP demo master. Quantities, dates and document numbers are made up for the demo. No call to another module is real.

**Flow of the planner's day:** Demand → Forecast → MPS → MRP → Capacity → Procure → Schedule → Release. The sidebar follows this order.

---

# A. Home

## 1. Workspace
**Purpose.** The planner's starting page: what needs attention today and where to go next.
**Cards (8, two rows)**
| Card | Shows |
|---|---|
| Open material shortages | Shortages not yet resolved (MRP tab). |
| Approvals waiting | Requests in the Approvals inbox. |
| Overloaded work centres | Work centres above the overload threshold. |
| Forecast accuracy | Average accuracy across forecast items. |
| Late work orders | Make work orders behind their due date. |
| Late purchase orders | POs promised later than needed. |
| Plans awaiting release | Production plans approved but not yet released to Make. |
| Master-data blockers | Items, work centres or suppliers that stop planning (a count only; fix them in Make or Chain). |

**Panels**
* **Plan-to-Produce**: 8 steps (Demand, Forecast, MPS, MRP, Capacity, Procure, Schedule, Release) each with a count; click one to open that screen.
* **Waiting for your decision**: pending approvals with tick (approve) and cross (reject).
* **Critical material shortages**: the open shortages with item, need date and quantity short.
* **Plan health** and **Coming up** panels summarise accuracy, capacity, delivery, stock, integration and the next calendar events.

---

# B. Planning

## 2. Demand Planning
**Purpose.** Collect demand from every channel, forecast it, and agree the forecast before it drives the plan.
**Cards (4):** Confirmed demand signals · Forecasts awaiting approval · Average forecast accuracy · Active forecast models.
**Tabs**
1. **Demand Signals.** Orders and signals that create demand.
   Columns: Signal ID · Source (Sales Order, Retail POS, Chain Store, Distributor, Project, Manual) · Reference · Item · Customer / Location · Quantity · Due Date · Priority (High, Medium, Low) · Status (Confirmed, Forecast Only, Consumed, Cancelled).
   Form / details only: UoM · Confirmed / Tentative · Sales Order Line No. · Plant · Created By.
   Action: **Net Against Forecast** (reduces the forecast by confirmed orders).
2. **Forecasts.** One forecast per item per period.
   Columns: Forecast ID · Item · Period (Dec 2026 to Mar 2027) · Forecast Qty · Actual (Last Month) · Confidence (High, Medium, Low) · Status (Draft, Pending Approval, Approved, Rejected).
   Form only: Model · Override Qty · Override Reason · Approved By · Approved At · Plant / Store · Version.
   Actions: Submit for Approval, Approve, Reject.
3. **Forecast Models.** The methods available.
   Columns: Model ID · Model · Type (Statistical, Judgmental, Machine Learning, Hybrid) · Used For · Accuracy (bar) · Status (Active, Inactive).
   Form only: Parameters · Last Trained · Items Covered · Horizon. Actions: Activate, Deactivate.
4. **Seasonality.** Seasonal patterns.
   Columns: Profile ID · Item · Season · Seasonal Index · Peak Month · Status.
   Form only: Monthly Indices (Jan–Dec) · Applies To.
5. **Forecast Accuracy** (read only). Forecast vs actual.
   Columns: Record ID · Item · Period · Forecast · Actual · Bias · Accuracy · Status. Details: MAPE · Tracking Signal · Model Used.
6. **Demand Netting** *(new).* Shows how forecast is consumed by real orders.
   Columns: ID · Item · Period · Forecast · Confirmed Orders · Consumed Forecast · Net Demand (calc) · Consumption Rule (Forward 7 days, Backward 7 days, Both 7 days, None) · Status (Netted, Pending).
7. **Promotions & Events** *(new).* Planned uplifts.
   Columns: Event ID · Promotion · Item / Group · Start · End · Uplift % · Channel (Retail, Distributor, Direct, All) · Status (Planned, Active, Completed, Cancelled).

---

## 3. MRP (Material Requirement Planning)
**Purpose.** Turn the master schedule into what to buy, make or move, and show shortages. Button **Run MRP** (top right) starts a simulated run.
**Cards (4):** Open material shortages · Purchase suggestions to approve · Production orders to approve · Last run (with its status).
**Tabs**
1. **Material Shortages.** Columns: Shortage ID · Item · Required · Available · Shortfall · Needed By · Status (Open, Purchase Raised, Resolved).
   Form only: On Order · MRP Run · Pegged To · Preferred Supplier · Lead Time · Action (Purchase Requisition, Transfer, Expedite, Work Order).
   Actions: Raise Purchase Requisition, Mark Resolved. (Created by MRP; edit and delete allowed, no manual add.)
2. **Planned Purchases.** Columns: Suggestion ID · Item · Qty · Suggested Vendor · Est. Cost · Required By · Status (Draft, Pending Approval, Approved, Rejected).
   Form only: Order-by Date · UoM · Lot-size Rule · MOQ · Rate Source · PR Number.
   Actions: Submit for Approval, Approve, Reject.
3. **Planned Production.** Columns: Suggestion ID · Item · Qty · Due Date · Work Center · Work Order · Status (Draft, Pending Approval, Approved, Released, Rejected).
   Form only: BOM Version · Routing · Start Date · Component Availability (Available, Partial, Short).
   Actions: Submit for Approval, Approve, Reject, Release to Make.
4. **Planned Transfers.** Columns: Suggestion ID · Item · Qty · From · To · Required By · Status.
   Form only: Transfer No. (Chain) · In-transit Qty. Actions: Submit for Approval, Approve, Reject.
5. **MRP Runs** (read only). Columns: Run ID · Run Date · Planning Horizon · Mode · Items Planned · Shortages Found · Run By · Status.
   Details: Plant · Demand Source Set · Duration · Parameter Snapshot · Error Log.
6. **Planned Orders** *(new).* Columns: Order ID · Type (Buy, Make, Move) · Item · Qty · Start · Due · Fence Zone (Frozen, Slushy, Liquid) · Status (Planned, Firmed, Released). Details: Pegging. Action: **Firm**.
7. **Action Messages** *(new).* Columns: Message ID · Item · Document · Message (Expedite, De-expedite, Cancel, Reschedule in, Reschedule out) · Current Date · Proposed Date · Status (Open, Done, Dismissed). Details: Reason. Action: Mark Done.

---

## 4. Master Schedule (MPS)
**Purpose.** Decide how much of each finished good to make in each month, firm it, and release it to MRP and Make.
**Cards (4):** Awaiting approval · Firmed plans · Released to Make · Periods short on ATP.
**Tabs**
1. **Master Schedule.** Columns: Plan ID · Item · Period · Forecast Demand · Customer Orders · MPS Qty · Status (Draft, Pending Approval, Firmed, Released, Rejected).
   Form only: Projected On-hand · Safety Stock · Firm / Planned · Make Plan No. · Plant.
   Actions: Submit for Approval, Firm Plan, Reject, Release to MRP & Make, Unfirm.
2. **Available to Promise** (read only). What can still be promised to new orders.
   Columns: Line · Item · Period · On Hand · Scheduled Receipts · MPS Supply · Committed Orders · Available to Promise · Status. Details: Cumulative ATP · Promise Date.
3. **Rough-cut Capacity** *(new).* Is the plan feasible at a high level?
   Columns: Line ID · Period · Work Centre · MPS Load Hrs · Available Hrs · Variance Hrs (calc) · Status (calc).
4. **Time Fences** *(new).* How far ahead plans are frozen.
   Columns: Fence ID · Item / Group · Demand Fence (days) · Planning Fence (days) · Frozen Horizon (days) · Status (Draft, Active, Inactive).

---

## 5. Capacity Planning
**Purpose.** Check that work centres, machines and people can deliver the plan.
**Cards (4):** Overall utilisation · Overloaded work centres · Near capacity · Workforce gaps (from HRMS).
**Tabs**
1. **Overview.** Bar per work centre: planned hours vs available hours with % and a status (Available, Near Capacity, Overloaded). Thresholds come from Planning Settings.
2. **Work Centers.** Columns: Work Center ID · Work Center · Plant · Available Hrs / Week · Planned Hrs / Week · Free Hrs (calc) · Load (calc) · Status (calc).
   Form only: Efficiency · Machines · Calendar · Setup Time · Cost Rate / hr. Action: Raise Capacity Exception.
3. **Machines.** Columns: Machine ID · Machine · Work Center · Available Hrs / Week · Planned Hrs / Week · Utilization (calc) · Status (calc).
   Form only: Maintenance Due · Downtime Hrs (30 days) · OEE.
4. **Workforce.** Columns: Plan ID · Resource / Skill · Work Center · Required · Available (HRMS) · Gap (calc) · Status (calc).
   Form only: Shift · Period · HRMS Job Opening No. Action: Request Hiring / Overtime.
5. **Shifts** (edit only, no add/delete). Columns: Shift ID · Shift · Plant · Hours / Day · Working Days · Headcount · Source · Status.
   Form only: Start · End · Break (min) · Overtime Limit (hrs/week).
6. **Load Leveling** *(new).* Columns: Suggestion ID · Work Centre · Week · Load · Suggested Move · Effect on Utilisation · Status (Suggested, Approved, Rejected). Action: Apply.
7. **Maintenance** *(new).* Columns: Window ID · Machine · Start · End · Type (Planned, Breakdown) · Capacity Lost (hrs) · Orders Affected · Status (Scheduled, In Progress, Completed).

---

## 6. Inventory Planning
**Purpose.** Keep stock between safety level and maximum, and replenish per location.
**Cards (4):** Below safety stock · At or below reorder point · Excess stock · Replenishments to action.
**Tabs**
1. **Policies.** Columns: Policy ID · Item · ABC (A, B, C) · Policy (Reorder Point, Min-Max, Periodic Review, Make-to-Order) · On Hand (Chain) · Safety Stock · Reorder Point · Max Qty · Lead Time (days) · Days of Cover (calc) · Stock Status (calc).
   Form only: Avg Daily Usage · Lot-size Rule · MOQ · Order Multiple · Service Level Target · Review Period (days) · XYZ Class. Action: Raise Replenishment.
2. **Replenishment.** Columns: Line ID · Location · Item · On Hand · Min · Max · Suggested Qty (calc) · Supply From · Status (Suggested, Pending Approval, Approved, Rejected).
   Form only: Type · In Transit · Reserved · Last Sale Date · Transfer No. Actions: Submit for Approval, Approve, Reject.
3. **Stock Position** *(new, read only).* Columns: Line ID · Item · Warehouse · On Hand · Reserved · In Transit · Quarantine · Available (calc).
4. **Excess & Obsolete** *(new).* Columns: Line ID · Item · On Hand · Days of Cover · Last Movement · Value · Recommended Action (Stop buying, Transfer, Scrap, Hold) · Status (Open, Done).
5. **ABC / XYZ** *(new).* Columns: Line ID · Item · Annual Usage Value · ABC · Demand Variability · XYZ · Recommended Policy.

---

## 7. Procurement Planning
**Purpose.** Plan what to buy and from whom, and track open POs. Top-right button **Planned purchases** jumps to the MRP suggestions.
**Cards (4):** Vendors in plan · Open purchase orders · Delayed deliveries · Requisitions sent to Chain.
**Tabs**
1. **Vendor Plan.** Columns: Vendor ID · Vendor · Category · Planned Orders · Lead Time (days) · On-Time Delivery · Rating · Tier (calc).
   Form only: Planned Spend · Capacity Limit (orders / month) · Preferred For Items.
2. **Open POs** (read only, from Chain). Columns: PO No. · Vendor · Item · Qty · Received · Promised Date · Delay (days) · Status (On Track, Delayed, Partially Received).
   Details: Need-by Date · Covers Shortage · Expedite Flag · Last Follow-up. Action: Expedite with Vendor.
3. **Requisitions** *(new).* Columns: PR No. · Item · Qty · Required By · Vendor · Plan Source · Chain Status (Draft, Approved, Converted, Rejected) · PO No.
4. **Expedite Board** *(new).* Columns: Line ID · PO No. · Item · Promised · Needed By · Gap (days) (calc) · Action (Call vendor, Re-date, Alternate source) · Owner · Status (Open, In Progress, Done).
5. **Sourcing** *(new).* Columns: Line ID · Item · Supplier · Priority · Lead Time (days) · Rate · MOQ · Split %.

---

## 8. Scheduling
**Purpose.** Place work orders on work centres by day, week and month, then publish to Make.
**Cards (4):** Operations scheduled · In progress · Delayed operations · Weeks published.
**Tabs**
1. **Gantt Board** *(upgraded).* Work centres down the side, days across. **Drag an operation card to another day** to reschedule it. A day with more than two operations shows a Conflict flag.
2. **Daily.** Columns: Slot · Date · Work Order · Item · Work Center · Qty · Shift · Status (Draft, Scheduled, In Progress, Delayed, Completed).
   Form only: Start Time · End Time · Operation · Machine · Setup (min) · Operator Count. Actions: Publish to Make, Flag as Delayed.
3. **Weekly.** Columns: Plan ID · Week · Work Orders · Total Qty · Work Centers · Status (Draft, Planned, In Progress, Completed).
4. **Monthly.** Columns: Plan ID · Month · Planned Work Orders · Planned Qty · Capacity Utilization · Status.
5. **Unscheduled** *(new).* Orders waiting for a slot. Columns: Line ID · Work Order · Item · Qty · Due · Priority · Reason Not Scheduled · Status (Open, Scheduled).

---

# C. Control

## 9. Exceptions
**Purpose.** Everything that threatens the plan, with an owner and a trail.
**Cards (4):** Open exceptions · High severity · Medium severity · Resolved.
**One tab, Exceptions.** Columns: Exception ID · Type (Material Shortage, Capacity Overload, Late Vendor Delivery, Forecast Deviation, Work Order Delay, Resource Gap, Integration Failure, Reconciliation Mismatch) · Entity · Detail · Severity (High, Medium, Low) · Owner · Raised · Status (Open, Under Review, Escalated, Resolved).
Form only: Due Date · Resolution Note · Linked Document · SLA Breach · Auto-raised by Rule. Actions: Acknowledge, Escalate, Resolve.

## 10. Approvals
**Purpose.** One inbox for every Plan item that needs a decision. Approved plans go on to Make, Chain and HRMS.
**Cards (4):** Waiting for a decision · Request types · Approved plans · Rejected.
**Tabs:** **Pending** (tick to approve, cross to reject) and **History**. Columns: Type (Sales Forecast, MPS Plan, Replenishment, Scenario, Purchase / Manufacturing / Transfer Suggestion) · Request · Reference · Status.

## 11. Release Tracker
**Purpose.** After release, follow what Make and Chain did with the plan.
**Cards (4):** Plans released to Make · Work orders open · Delayed work orders · Blocked in release queue.
**Tabs** (all read only except where noted)
1. **Production Plans.** Columns: ID · Plan No. · MPS Source · Items · Qty · Make Status (Draft, Submitted, Approved, Released, Failed) · Work Orders Created. Details: Released By · Released At · Error. Action: **Release to Make**.
2. **Work Orders.** Columns: ID · WO No. · Item · Qty Planned · Qty Completed · Scrap · Start · Due · Work Centre · Delay (days) (calc) · Plan vs Actual (calc) · Status (Released, In Progress, Completed, Delayed).
3. **PRs & POs.** Columns: ID · Type (PR, PO) · Document No. · Item · Qty · Vendor · Approval (Draft, Pending, Approved, Rejected) · Promised · Received · Late (calc).
4. **Transfers.** Columns: ID · TR No. · Item · Qty · From · To · Status (Requested, Approved, Dispatched, Received).
5. **Release Queue** (editable). Columns: Queue ID · Item · Document Type (Production Plan, Purchase Requisition, Transfer, PO Expedite) · Planned Date · Approver · Blocker · Status (Ready, Blocked, Released). Action: Release.

# D. Integration

## 12. Integration Hub
**Purpose.** Watch the conversation between Plan and the other modules.
**Cards (4):** Delivery success rate · Retrying or failed · Dead-letter events · Reconciliation exceptions.
**Tabs**
1. **Overview.** A card for each connected system (Make, Chain, Finance, HRMS, Sales / CRM, Retail, Reporting): what it does for Plan, how Plan connects (endpoint and auth), health badge, and counts in and out. Below: the Integration rules.
2. **Event Monitor** (read only). Columns: Event ID · Event · Direction (Outbound, Inbound) · Source · Target · Document · Attempts · Time · Status (Success, Processing, Retry Pending, Failed, Dead Letter, Reconciliation Required). Details: Endpoint · Idempotency Key · Correlation ID · Error. Actions: Retry, Move to Dead Letter, Mark Reconciled.
3. **Data Contracts.** One row per agreement between modules. Columns: Contract ID · Integration Name · Source Module · Target Module · Trigger (Event, API, Schedule, Webhook, Batch) · API / Event · Idempotency · Owner · SLA · Status (Active, Draft, Paused). Form only: Business Purpose · Mapping · Workflow · Business Rule · Accounting Impact · Inventory Impact · Security · Retry / Error · Audit · Reconciliation · Reports.
4. **Reconciliation** (read only). Columns: Recon ID · Reconciliation · Document · Plan · Actual · Variance · Owner · Status (Matched, Exception, Resolved). Details: Compared Against. Actions: Resolve Variance, Raise Exception.
5. **Connections** *(new).* Columns: Connection ID · System (Make, Chain, Retail, HRMS, Finance) · Base URL · Auth Type · Key Status (Active, Expiring, Missing) · Tenant · Last Success · Status (Connected, Failed, Not tested). Details: Rate Limit. Action: Test Connection (simulated).
6. **Sync Jobs** *(new).* Columns: Job ID · Job · Schedule · Last Run · Records Read · Next Run · Status (Success, Running, Failed, Paused). Details: Cursor / Since.

---

# E. System

## 13. Planning Settings
Buttons: **Discard changes** and **Save Settings**. Five groups; click a group to open it.
1. **Planning parameters:** Planning horizon · Frozen fence · Slushy fence · Default forecast model · Forecast time bucket · Lot-sizing rule · Safety stock method.
2. **Calendar, fences & numbering** *(new):* Planning time bucket · Demand time fence · Planning time fence · Service-level target · Working calendar · Plan currency · Document numbering.
3. **Capacity & accuracy thresholds:** Near-capacity warning · Overload threshold · Low forecast accuracy.
4. **MRP & approvals:** Automatic MRP run · Net-change runs · Include approved forecasts in MRP · Consume forecast against sales orders · Publish approved plans automatically · Purchase approval threshold · Late-delivery exception after.
5. **Integration:** switches to receive demand from Sales / CRM, receive store demand from Retail, exchange stock and PO data with Chain, exchange orders and progress with Make, read shifts and leave from HRMS, share plan cost summary with Finance; retry attempts before dead letter; retry back-off.

## 14. Administration
**Purpose.** People, permissions, approval rules and the audit trail.
**Tabs**
1. **Roles & Permissions.** Grid of roles (Supply Chain Manager, Demand Planner, Materials Planner, Production Scheduler, Procurement Analyst, Plant Manager read-only) by screen group. Click a cell to set Full access, View only or No access.
2. **Users.** Columns: User ID · Name · Role · Plant · Last Sign-in · Status (Active, Inactive). Form only: Work Email.
3. **Workflows.** Approval rules. Columns: Workflow ID · Applies To · Approval Chain · Threshold (₹) · Decision SLA (hrs) · Status.
4. **Companies.** Columns: Company ID · Legal Entity · Country · Base Currency (INR, USD, AED, EUR) · Plants (calc) · Status.
5. **Plants.** Columns: Plant ID · Plant · Company · Location · Work Centers (calc) · Status.
6. **Audit Log** (read only). Columns: Timestamp · Actor · Action · Record · Module · IP Address.
7. **Notification Rules** *(new).* Columns: Rule ID · Trigger · Channel (In-app, Email, In-app + Email) · Recipients · Threshold · Status (Draft, Active, Inactive).

---

# Shell: on every screen
* **Search** across items, work centres, POs, events and more.
* **Company and plant switcher** at the top of the sidebar.
* **Approvals shortcut** and **notification bell** with counts.
* **Dark mode** toggle and **user menu** with Log out.
* On phones the sidebar becomes a drawer and tables scroll sideways.
