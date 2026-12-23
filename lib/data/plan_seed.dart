import 'package:intl/intl.dart';

import 'erp_map.dart';
import 'plan_core.dart';
import 'plan_entities.dart';

String _short(int off) => DateFormat('dd MMM').format(today().add(Duration(days: off)));
String _horizon(int a, int b) =>
    '${_short(a)} – ${DateFormat('dd MMM yyyy').format(today().add(Duration(days: b)))}';

String _weekLabel(int weeksAhead) {
  final t = today();
  final start = t.subtract(Duration(days: t.weekday - 1)).add(Duration(days: 7 * weeksAhead));
  final end = start.add(const Duration(days: 6));
  return 'Week of ${DateFormat('dd MMM').format(start)} – ${DateFormat('dd MMM').format(end)}';
}

Rec _it(String code, Rec rest) => {'item': code, 'name': itemName(code), ...rest};

Map<String, List<Rec>> buildSeed() {
  int n = 0;
  String c(String p) => '$p${(++n).toString().padLeft(3, '0')}';
  List<Rec> coded(String prefix, List<Rec> rows) {
    n = 0;
    return [
      for (final r in rows) {'code': c(prefix), ...r}
    ];
  }

  return {
    // ── Demand ─────────────────────────────────────────────────────────
    'signals': coded('DS-', [
      _it('FG-4001', {'source': 'Sales Order', 'reference': 'SO-20418', 'customer': 'Hindustan Air Systems', 'qty': 18, 'dueDate': dOff(9), 'priority': 'High', 'status': 'Confirmed'}),
      _it('FG-4002', {'source': 'Sales Order', 'reference': 'SO-20421', 'customer': 'Tata Conveyor Works', 'qty': 12, 'dueDate': dOff(12), 'priority': 'Medium', 'status': 'Confirmed'}),
      _it('FG-4003', {'source': 'Retail POS', 'reference': 'POS-WEEKLY-W50', 'customer': 'Retail network (all stores)', 'qty': 14, 'dueDate': dOff(7), 'priority': 'Medium', 'status': 'Confirmed'}),
      _it('FG-4001', {'source': 'Chain Store', 'reference': 'CHS-REQ-118', 'customer': 'Mumbai Retail Store', 'qty': 8, 'dueDate': dOff(5), 'priority': 'High', 'status': 'Confirmed'}),
      _it('FG-4003', {'source': 'Distributor', 'reference': 'DST-5531', 'customer': 'Apex Industrial Distributors', 'qty': 6, 'dueDate': dOff(20), 'priority': 'Low', 'status': 'Forecast Only'}),
      _it('FG-4002', {'source': 'Project', 'reference': 'PRJ-0047', 'customer': 'Project Meridian (Projects)', 'qty': 10, 'dueDate': dOff(25), 'priority': 'Medium', 'status': 'Confirmed'}),
      _it('FG-4003', {'source': 'Sales Order', 'reference': 'SO-20403', 'customer': 'Kirloskar Gear Works', 'qty': 15, 'dueDate': dOff(-3), 'priority': 'High', 'status': 'Consumed'}),
      _it('FG-4002', {'source': 'Distributor', 'reference': 'DST-5498', 'customer': 'Apex Industrial Distributors', 'qty': 4, 'dueDate': dOff(30), 'priority': 'Low', 'status': 'Forecast Only'}),
    ]),
    'models': coded('FM-', [
      {'name': 'Moving Average (3-Month)', 'type': 'Statistical', 'accuracy': 82, 'usedFor': 'Fast-moving finished goods', 'status': 'Active'},
      {'name': 'Exponential Smoothing', 'type': 'Statistical', 'accuracy': 87, 'usedFor': 'Seasonal finished goods', 'status': 'Active'},
      {'name': 'Linear Regression — Trend', 'type': 'Statistical', 'accuracy': 79, 'usedFor': 'Steady growth items', 'status': 'Active'},
      {'name': 'Sales Rep Manual Override', 'type': 'Judgmental', 'accuracy': 71, 'usedFor': 'New product launches', 'status': 'Active'},
      {'name': 'Seasonal Index Model', 'type': 'Statistical', 'accuracy': 85, 'usedFor': 'Weather-driven demand items', 'status': 'Active'},
      {'name': 'ML Demand Sensing (Gradient Boosting)', 'type': 'Machine Learning', 'accuracy': 90, 'usedFor': 'High-volume SKUs with POS data', 'status': 'Inactive'},
    ]),
    'forecasts': coded('FC-', [
      _it('FG-4001', {'period': monthLabel(0), 'model': 'Exponential Smoothing', 'forecastQty': 45, 'actualLastMonth': 38, 'confidence': 'High', 'status': 'Approved'}),
      _it('FG-4002', {'period': monthLabel(0), 'model': 'Seasonal Index Model', 'forecastQty': 26, 'actualLastMonth': 22, 'confidence': 'Medium', 'status': 'Approved'}),
      _it('FG-4003', {'period': monthLabel(0), 'model': 'Moving Average (3-Month)', 'forecastQty': 38, 'actualLastMonth': 35, 'confidence': 'High', 'status': 'Approved'}),
      _it('FG-4002', {'period': monthLabel(1), 'model': 'Linear Regression — Trend', 'forecastQty': 28, 'actualLastMonth': null, 'confidence': 'Medium', 'status': 'Pending Approval'}),
      _it('FG-4001', {'period': monthLabel(1), 'model': 'Exponential Smoothing', 'forecastQty': 48, 'actualLastMonth': null, 'confidence': 'Medium', 'status': 'Draft'}),
      _it('FG-4003', {'period': monthLabel(1), 'model': 'Moving Average (3-Month)', 'forecastQty': 40, 'actualLastMonth': null, 'confidence': 'Medium', 'status': 'Draft'}),
    ]),
    'seasonal': coded('SP-', [
      _it('FG-4001', {'season': 'Summer (Apr–Jun)', 'seasonalIndex': 1.35, 'peakMonth': 'May', 'status': 'Active'}),
      _it('FG-4002', {'season': 'Monsoon (Jul–Sep)', 'seasonalIndex': 1.18, 'peakMonth': 'August', 'status': 'Active'}),
      _it('FG-4003', {'season': 'Festive (Oct–Dec)', 'seasonalIndex': 1.42, 'peakMonth': 'November', 'status': 'Active'}),
      _it('FG-4002', {'season': 'Summer (Apr–Jun)', 'seasonalIndex': 1.10, 'peakMonth': 'May', 'status': 'Active'}),
    ]),
    'accuracy': coded('FA-', [
      _it('FG-4001', {'period': monthLabel(-1), 'forecastQty': 42, 'actualQty': 38}),
      _it('FG-4002', {'period': monthLabel(-1), 'forecastQty': 24, 'actualQty': 22}),
      _it('FG-4003', {'period': monthLabel(-1), 'forecastQty': 36, 'actualQty': 35}),
      _it('FG-4001', {'period': monthLabel(-2), 'forecastQty': 40, 'actualQty': 41}),
      _it('FG-4002', {'period': monthLabel(-2), 'forecastQty': 25, 'actualQty': 23}),
      _it('FG-4003', {'period': monthLabel(-2), 'forecastQty': 34, 'actualQty': 36}),
    ]),

    // ── Supply ─────────────────────────────────────────────────────────
    'mrpRuns': [
      {'code': 'MRP-2026-072', 'date': dOff(-1), 'horizon': _horizon(-1, 60), 'mode': 'Net change', 'itemsPlanned': 12, 'shortagesFound': 5, 'runBy': 'Anita Deshmukh', 'status': 'Completed'},
      {'code': 'MRP-2026-071', 'date': dOff(-15), 'horizon': _horizon(-15, 45), 'mode': 'Net change', 'itemsPlanned': 12, 'shortagesFound': 3, 'runBy': 'Anita Deshmukh', 'status': 'Completed'},
      {'code': 'MRP-2026-070', 'date': dOff(-29), 'horizon': _horizon(-29, 31), 'mode': 'Regenerative', 'itemsPlanned': 11, 'shortagesFound': 4, 'runBy': 'Vikram Shah', 'status': 'Completed'},
      {'code': 'MRP-2026-069', 'date': dOff(-43), 'horizon': _horizon(-43, 17), 'mode': 'Net change', 'itemsPlanned': 11, 'shortagesFound': 2, 'runBy': 'System (scheduled)', 'status': 'Completed'},
    ],
    'shortages': coded('SH-', [
      _it('RM-1010', {'required': 90, 'available': 25, 'onOrder': 0, 'neededBy': dOff(5), 'mrpRun': 'MRP-2026-072', 'status': 'Open'}),
      _it('RM-1003', {'required': 52, 'available': 34, 'onOrder': 0, 'neededBy': dOff(3), 'mrpRun': 'MRP-2026-072', 'status': 'Open'}),
      _it('RM-1012', {'required': 40, 'available': 12, 'onOrder': 0, 'neededBy': dOff(7), 'mrpRun': 'MRP-2026-072', 'status': 'Open'}),
      _it('RM-1002', {'required': 110, 'available': 70, 'onOrder': 50, 'neededBy': dOff(10), 'mrpRun': 'MRP-2026-072', 'status': 'Purchase Raised'}),
      _it('RM-1004', {'required': 520, 'available': 420, 'onOrder': 200, 'neededBy': dOff(4), 'mrpRun': 'MRP-2026-072', 'status': 'Purchase Raised'}),
    ]),
    'suggPurchase': coded('PS-', [
      _it('RM-1010', {'qty': 70, 'vendor': 'Volt Motors & Drives', 'estCost': 62300, 'requiredBy': dOff(5), 'status': 'Pending Approval'}),
      _it('RM-1003', {'qty': 20, 'vendor': 'Volt Motors & Drives', 'estCost': 137000, 'requiredBy': dOff(3), 'status': 'Pending Approval'}),
      _it('RM-1012', {'qty': 30, 'vendor': 'Bharat Steel Traders', 'estCost': 63000, 'requiredBy': dOff(7), 'status': 'Approved'}),
      _it('RM-1002', {'qty': 50, 'vendor': 'Precision Castings Co.', 'estCost': 32000, 'requiredBy': dOff(10), 'status': 'Approved'}),
      _it('RM-1004', {'qty': 200, 'vendor': 'Fastline Fasteners', 'estCost': 29000, 'requiredBy': dOff(4), 'status': 'Approved'}),
    ]),
    'suggMfg': coded('SM-', [
      _it('SA-2001', {'qty': 35, 'dueDate': dOff(4), 'workCenter': 'CNC Machining', 'workOrder': '', 'status': 'Pending Approval'}),
      _it('SA-2002', {'qty': 45, 'dueDate': dOff(3), 'workCenter': 'Welding Bay', 'workOrder': '', 'status': 'Approved'}),
      _it('FG-4002', {'qty': 26, 'dueDate': dOff(5), 'workCenter': 'Assembly Line', 'workOrder': '', 'status': 'Pending Approval'}),
      _it('FG-4003', {'qty': 38, 'dueDate': dOff(10), 'workCenter': 'Assembly Line', 'workOrder': 'WO-8844', 'status': 'Released'}),
    ]),
    'suggTransfer': coded('ST-', [
      _it('FG-4001', {'qty': 20, 'from': 'Finished Goods (WH-FG)', 'to': 'Mumbai Retail Store', 'requiredBy': dOff(6), 'status': 'Pending Approval'}),
      _it('FG-4003', {'qty': 12, 'from': 'Finished Goods (WH-FG)', 'to': 'Delhi Retail Store', 'requiredBy': dOff(9), 'status': 'Approved'}),
      _it('FG-4002', {'qty': 6, 'from': 'Finished Goods (WH-FG)', 'to': 'Hyderabad Retail Store', 'requiredBy': dOff(12), 'status': 'Pending Approval'}),
    ]),
    'mps': coded('MPS-', [
      _it('FG-4001', {'period': monthLabel(0), 'demandForecast': 45, 'existingOrders': 10, 'mpsQty': 55, 'status': 'Firmed'}),
      _it('FG-4002', {'period': monthLabel(0), 'demandForecast': 26, 'existingOrders': 8, 'mpsQty': 33, 'status': 'Firmed'}),
      _it('FG-4003', {'period': monthLabel(0), 'demandForecast': 38, 'existingOrders': 15, 'mpsQty': 53, 'status': 'Released'}),
      _it('FG-4002', {'period': monthLabel(1), 'demandForecast': 28, 'existingOrders': 0, 'mpsQty': 28, 'status': 'Pending Approval'}),
      _it('FG-4001', {'period': monthLabel(1), 'demandForecast': 48, 'existingOrders': 0, 'mpsQty': 48, 'status': 'Draft'}),
    ]),
    'atp': coded('ATP-', [
      _it('FG-4001', {'period': monthLabel(0), 'onHand': 64, 'receipts': 10, 'mpsSupply': 55, 'committed': 98}),
      _it('FG-4001', {'period': monthLabel(1), 'onHand': 0, 'receipts': 0, 'mpsSupply': 48, 'committed': 40}),
      _it('FG-4002', {'period': monthLabel(0), 'onHand': 38, 'receipts': 5, 'mpsSupply': 33, 'committed': 52}),
      _it('FG-4002', {'period': monthLabel(1), 'onHand': 0, 'receipts': 0, 'mpsSupply': 30, 'committed': 34}),
      _it('FG-4003', {'period': monthLabel(0), 'onHand': 52, 'receipts': 0, 'mpsSupply': 53, 'committed': 70}),
      _it('FG-4003', {'period': monthLabel(1), 'onHand': 0, 'receipts': 0, 'mpsSupply': 40, 'committed': 46}),
    ]),

    // ── Capacity ───────────────────────────────────────────────────────
    // Machines MC-001..MC-007 (mfg_machines). MC-008 (Press Brake 100T) is inactive and awaiting
    // disposal in Make, so it carries no capacity. Weekly hours follow the work centre's shifts
    // (SH-A 48 h Mon-Sat; CNC Machining also runs SH-B, 40 h Mon-Fri).
    'machines': coded('MC-', [
      {'machine': 'CNC Lathe 1', 'workCenter': 'CNC Machining', 'availableHrsWeek': 88, 'plannedHrsWeek': 78},
      {'machine': 'CNC Lathe 2', 'workCenter': 'CNC Machining', 'availableHrsWeek': 88, 'plannedHrsWeek': 72},
      {'machine': 'MIG Welder 400A', 'workCenter': 'Welding Bay', 'availableHrsWeek': 48, 'plannedHrsWeek': 38},
      {'machine': 'Powder Coating Booth', 'workCenter': 'Paint Shop', 'availableHrsWeek': 48, 'plannedHrsWeek': 30},
      {'machine': 'Assembly Station 1', 'workCenter': 'Assembly Line', 'availableHrsWeek': 48, 'plannedHrsWeek': 46},
      {'machine': 'Airflow Test Rig', 'workCenter': 'Testing & QC', 'availableHrsWeek': 48, 'plannedHrsWeek': 34},
      {'machine': 'Fiber Laser Cutter 3 kW', 'workCenter': 'Sheet Metal', 'availableHrsWeek': 48, 'plannedHrsWeek': 38},
    ]),
    'workCenters': [
      {'code': 'WC-01', 'workCenter': 'CNC Machining', 'plant': kPlants[0], 'availableHrsWeek': 176, 'plannedHrsWeek': 150},
      {'code': 'WC-02', 'workCenter': 'Welding Bay', 'plant': kPlants[2], 'availableHrsWeek': 48, 'plannedHrsWeek': 38},
      {'code': 'WC-03', 'workCenter': 'Paint Shop', 'plant': kPlants[1], 'availableHrsWeek': 48, 'plannedHrsWeek': 30},
      {'code': 'WC-04', 'workCenter': 'Assembly Line', 'plant': kPlants[1], 'availableHrsWeek': 48, 'plannedHrsWeek': 46},
      {'code': 'WC-05', 'workCenter': 'Testing & QC', 'plant': kPlants[1], 'availableHrsWeek': 48, 'plannedHrsWeek': 34},
      {'code': 'WC-06', 'workCenter': 'Sheet Metal', 'plant': kPlants[2], 'availableHrsWeek': 48, 'plannedHrsWeek': 38},
    ],
    // Crew requirement from the Make crew plan (CR-01..CR-06) against the employees HRMS has on each shift.
    'resources': coded('RS-', [
      {'resource': 'CNC Operators', 'workCenter': 'CNC Machining', 'required': 3, 'available': 2},
      {'resource': 'Welders', 'workCenter': 'Welding Bay', 'required': 1, 'available': 1},
      {'resource': 'Assembly Technicians', 'workCenter': 'Assembly Line', 'required': 3, 'available': 2},
      {'resource': 'QC Inspectors', 'workCenter': 'Testing & QC', 'required': 1, 'available': 1},
      {'resource': 'Painters', 'workCenter': 'Paint Shop', 'required': 1, 'available': 1},
    ]),
    // SH-A and SH-B as defined in HRMS (hcm_shifts); headcount = employees assigned (hcm_shift_assignments).
    'shifts': coded('SF-', [
      {'shift': 'General Shift (09:00–17:30)', 'plant': kPlants[1], 'hours': 8, 'days': 'Mon–Sat', 'headcount': 11, 'source': 'HRMS · Attendance', 'status': 'Active'},
      {'shift': 'Second Shift (17:30–02:00)', 'plant': kPlants[0], 'hours': 8, 'days': 'Mon–Fri', 'headcount': 1, 'source': 'HRMS · Attendance', 'status': 'Active'},
    ]),

    // ── Inventory planning ─────────────────────────────────────────────
    'invPolicies': coded('IP-', [
      _it('RM-1001', {'abc': 'A', 'policy': 'Reorder Point', 'onHand': 2000, 'safetyStock': 200, 'reorderPoint': 400, 'maxQty': 3000, 'leadTime': 7, 'dailyUse': 45}),
      _it('RM-1002', {'abc': 'A', 'policy': 'Reorder Point', 'onHand': 70, 'safetyStock': 10, 'reorderPoint': 30, 'maxQty': 120, 'leadTime': 10, 'dailyUse': 3}),
      _it('RM-1010', {'abc': 'B', 'policy': 'Reorder Point', 'onHand': 25, 'safetyStock': 10, 'reorderPoint': 40, 'maxQty': 100, 'leadTime': 7, 'dailyUse': 2}),
      _it('RM-1006', {'abc': 'C', 'policy': 'Min-Max', 'onHand': 60, 'safetyStock': 20, 'reorderPoint': 30, 'maxQty': 50, 'leadTime': 7, 'dailyUse': 1}),
      _it('RM-1004', {'abc': 'B', 'policy': 'Min-Max', 'onHand': 420, 'safetyStock': 50, 'reorderPoint': 120, 'maxQty': 600, 'leadTime': 7, 'dailyUse': 12}),
      _it('RM-1003', {'abc': 'A', 'policy': 'Reorder Point', 'onHand': 34, 'safetyStock': 30, 'reorderPoint': 40, 'maxQty': 80, 'leadTime': 14, 'dailyUse': 2}),
      _it('RM-1012', {'abc': 'A', 'policy': 'Reorder Point', 'onHand': 12, 'safetyStock': 15, 'reorderPoint': 25, 'maxQty': 50, 'leadTime': 7, 'dailyUse': 1}),
      _it('FG-4001', {'abc': 'A', 'policy': 'Make-to-Order', 'onHand': 12, 'safetyStock': 4, 'reorderPoint': 10, 'maxQty': 20, 'leadTime': 4, 'dailyUse': 1}),
    ]),
    'replenish': coded('RP-', [
      _it('FG-4001', {'location': 'Mumbai Retail Store', 'locationType': 'Retail Store', 'onHand': 4, 'minQty': 10, 'maxQty': 30, 'source': 'Finished Goods (WH-FG)', 'status': 'Suggested'}),
      _it('FG-4003', {'location': 'Delhi Retail Store', 'locationType': 'Retail Store', 'onHand': 6, 'minQty': 12, 'maxQty': 30, 'source': 'Finished Goods (WH-FG)', 'status': 'Pending Approval'}),
      _it('FG-4002', {'location': 'Hyderabad Retail Store', 'locationType': 'Retail Store', 'onHand': 3, 'minQty': 8, 'maxQty': 20, 'source': 'Finished Goods (WH-FG)', 'status': 'Approved'}),
      _it('FG-4001', {'location': 'Finished Goods (WH-FG)', 'locationType': 'Warehouse', 'onHand': 12, 'minQty': 15, 'maxQty': 40, 'source': 'Make (new production)', 'status': 'Suggested'}),
      _it('FG-4003', {'location': 'Finished Goods (WH-FG)', 'locationType': 'Warehouse', 'onHand': 7, 'minQty': 15, 'maxQty': 45, 'source': 'Make (new production)', 'status': 'Pending Approval'}),
      _it('FG-4002', {'location': 'Mumbai Retail Store', 'locationType': 'Retail Store', 'onHand': 5, 'minQty': 10, 'maxQty': 25, 'source': 'Finished Goods (WH-FG)', 'status': 'Approved'}),
    ]),

    // ── Procurement ────────────────────────────────────────────────────
    // Suppliers SUP-01..SUP-04 and job workers SUP-JW1/JW2 (core_suppliers). Lead time is the supplier's
    // lead days; on-time % and rating are performance measures Plan calculates from purchase orders.
    'vendorPlan': coded('VP-', [
      {'vendor': 'Bharat Steel Traders', 'category': 'Steel, Paint & Packing', 'plannedOrders': 2, 'leadTime': 5, 'onTimePct': 94, 'rating': 4.6},
      {'vendor': 'Precision Castings Co.', 'category': 'Castings', 'plannedOrders': 1, 'leadTime': 10, 'onTimePct': 88, 'rating': 4.2},
      {'vendor': 'Volt Motors & Drives', 'category': 'Motors & Electrical', 'plannedOrders': 2, 'leadTime': 14, 'onTimePct': 91, 'rating': 4.5},
      {'vendor': 'Fastline Fasteners', 'category': 'Fasteners & Bearings', 'plannedOrders': 1, 'leadTime': 3, 'onTimePct': 85, 'rating': 4.0},
      {'vendor': 'Shakti Galvanizers', 'category': 'Job Workers', 'plannedOrders': 1, 'leadTime': 4, 'onTimePct': 96, 'rating': 4.7},
      {'vendor': 'Coatwell Powder Coaters', 'category': 'Job Workers', 'plannedOrders': 1, 'leadTime': 3, 'onTimePct': 89, 'rating': 4.3},
    ]),
    'openPOs': [
      {'code': 'PO-4501', 'vendor': 'Precision Castings Co.', ..._it('RM-1002', {'qty': 50, 'received': 0, 'promised': dOff(10), 'expected': dOff(10), 'status': 'On Track'})},
      {'code': 'PO-4502', 'vendor': 'Bharat Steel Traders', ..._it('RM-1012', {'qty': 30, 'received': 0, 'promised': dOff(4), 'expected': dOff(7), 'status': 'Delayed'})},
      {'code': 'PO-4503', 'vendor': 'Volt Motors & Drives', ..._it('RM-1010', {'qty': 70, 'received': 0, 'promised': dOff(5), 'expected': dOff(5), 'status': 'On Track'})},
      {'code': 'PO-4504', 'vendor': 'Fastline Fasteners', ..._it('RM-1004', {'qty': 200, 'received': 100, 'promised': dOff(4), 'expected': dOff(4), 'status': 'Partially Received'})},
      {'code': 'PO-4505', 'vendor': 'Volt Motors & Drives', ..._it('RM-1003', {'qty': 20, 'received': 0, 'promised': dOff(3), 'expected': dOff(9), 'status': 'Delayed'})},
      {'code': 'PO-4506', 'vendor': 'Bharat Steel Traders', ..._it('RM-1006', {'qty': 50, 'received': 0, 'promised': dOff(6), 'expected': dOff(6), 'status': 'On Track'})},
    ],

    // ── Scheduling & calendar ──────────────────────────────────────────
    'schedDaily': coded('SCH-', [
      {'date': dOff(0), 'workOrder': 'WO-8840', ..._it('FG-4002', {'workCenter': 'Assembly Line', 'qty': 8, 'shift': 'General Shift (09:00–17:30)', 'status': 'In Progress'})},
      {'date': dOff(0), 'workOrder': 'WO-8841', ..._it('FG-4001', {'workCenter': 'Paint Shop', 'qty': 10, 'shift': 'General Shift (09:00–17:30)', 'status': 'Scheduled'})},
      {'date': dOff(1), 'workOrder': 'WO-8842', ..._it('FG-4003', {'workCenter': 'Sheet Metal', 'qty': 15, 'shift': 'General Shift (09:00–17:30)', 'status': 'Scheduled'})},
      {'date': dOff(1), 'workOrder': 'WO-8841', ..._it('FG-4001', {'workCenter': 'Assembly Line', 'qty': 10, 'shift': 'General Shift (09:00–17:30)', 'status': 'Scheduled'})},
      {'date': dOff(2), 'workOrder': 'WO-8844', ..._it('SA-2001', {'workCenter': 'CNC Machining', 'qty': 35, 'shift': 'General Shift (09:00–17:30)', 'status': 'Draft'})},
      {'date': dOff(3), 'workOrder': 'WO-8845', ..._it('SA-2002', {'workCenter': 'Welding Bay', 'qty': 45, 'shift': 'General Shift (09:00–17:30)', 'status': 'Scheduled'})},
      {'date': dOff(4), 'workOrder': 'WO-8846', ..._it('FG-4002', {'workCenter': 'CNC Machining', 'qty': 12, 'shift': 'Second Shift (17:30–02:00)', 'status': 'Scheduled'})},
      {'date': dOff(7), 'workOrder': 'WO-8843', ..._it('FG-4003', {'workCenter': 'Testing & QC', 'qty': 6, 'shift': 'General Shift (09:00–17:30)', 'status': 'Scheduled'})},
    ]),
    'schedWeekly': coded('WK-', [
      {'week': _weekLabel(0), 'workOrders': 3, 'totalQty': 33, 'workCenters': 'Assembly Line, Paint Shop', 'status': 'In Progress'},
      {'week': _weekLabel(1), 'workOrders': 2, 'totalQty': 21, 'workCenters': 'CNC Machining, Welding Bay', 'status': 'Planned'},
      {'week': _weekLabel(2), 'workOrders': 2, 'totalQty': 26, 'workCenters': 'Assembly Line, Testing & QC', 'status': 'Planned'},
      {'week': _weekLabel(3), 'workOrders': 1, 'totalQty': 18, 'workCenters': 'CNC Machining', 'status': 'Draft'},
    ]),
    'schedMonthly': coded('MN-', [
      {'month': monthLong(0), 'plannedWorkOrders': 8, 'plannedQty': 113, 'capacityUtil': 82, 'status': 'In Progress'},
      {'month': monthLong(1), 'plannedWorkOrders': 6, 'plannedQty': 96, 'capacityUtil': 74, 'status': 'Planned'},
      {'month': monthLong(2), 'plannedWorkOrders': 5, 'plannedQty': 80, 'capacityUtil': 65, 'status': 'Draft'},
    ]),
    'calEvents': coded('CE-', [
      {'date': dOff(-1), 'event': 'MRP Run — MRP-2026-072 completed', 'type': 'MRP', 'source': 'Plan'},
      {'date': dOff(0), 'event': 'WO-8840 scheduled — Assembly Line', 'type': 'Schedule', 'source': 'Make'},
      {'date': dOff(1), 'event': 'WO-8842 scheduled — Sheet Metal', 'type': 'Schedule', 'source': 'Make'},
      {'date': dOff(2), 'event': 'S&OP Demand Review meeting', 'type': 'Planning', 'source': 'Plan'},
      {'date': dOff(3), 'event': 'Motor 2 HP 3-phase shortage needed by', 'type': 'Shortage', 'source': 'Plan'},
      {'date': dOff(4), 'event': 'Bearing 6205-2RS shortage needed by', 'type': 'Shortage', 'source': 'Plan'},
      {'date': dOff(5), 'event': 'Copper Wire shortage needed by', 'type': 'Shortage', 'source': 'Plan'},
      {'date': dOff(6), 'event': 'Plant holiday — Pune Plant 2', 'type': 'Holiday', 'source': 'HRMS'},
      {'date': dOff(7), 'event': 'WO-8843 scheduled — Testing & QC', 'type': 'Schedule', 'source': 'Make'},
      {'date': dOff(8), 'event': 'Quarterly lathe service — CNC Lathe 1', 'type': 'Maintenance', 'source': 'Make'},
      {'date': dOff(10), 'event': 'Aluminium Impeller Casting PO required by', 'type': 'Procurement', 'source': 'Chain'},
      {'date': dOff(12), 'event': 'Shift pattern change — Second Shift (SH-B)', 'type': 'Shift Change', 'source': 'HRMS'},
      {'date': dOff(16), 'event': 'Monthly MPS closing & next-month MPS review', 'type': 'Planning', 'source': 'Plan'},
    ]),

    // ── S&OP ───────────────────────────────────────────────────────────
    'scenarios': coded('SC-', [
      {'name': 'Festive season demand +20%', 'type': 'Demand Surge', 'demandChange': 20, 'capacityChange': 0, 'leadTimeChange': 0, 'serviceLevel': 87.0, 'costImpact': 840000, 'owner': 'Anita Deshmukh', 'status': 'Simulated'},
      {'name': 'Assembly Line down for 5 days', 'type': 'Capacity Loss', 'demandChange': 0, 'capacityChange': -15, 'leadTimeChange': 0, 'serviceLevel': 90.3, 'costImpact': 540000, 'owner': 'Vikram Shah', 'status': 'Approved'},
      {'name': 'Precision Castings +7 day delay', 'type': 'Supplier Delay', 'demandChange': 0, 'capacityChange': 0, 'leadTimeChange': 7, 'serviceLevel': 93.5, 'costImpact': 126000, 'owner': 'Rohan Iyer', 'status': 'Pending Approval'},
      {'name': 'New product launch — IB-300 blower', 'type': 'New Product Launch', 'demandChange': 8, 'capacityChange': 0, 'leadTimeChange': 0, 'serviceLevel': null, 'costImpact': null, 'owner': 'Meera Nair', 'status': 'Draft'},
    ]),
    'sopCycle': coded('SOP-', [
      {'step': 'Data Gathering', 'owner': 'Rohan Iyer', 'dueDate': dOff(-12), 'output': 'Cleansed sales, POS and inventory data', 'notes': 'Sales/CRM, Retail and Chain feeds validated.', 'status': 'Completed'},
      {'step': 'Demand Review', 'owner': 'Anita Deshmukh', 'dueDate': dOff(-8), 'output': 'Consensus demand plan', 'notes': 'Forecast overrides agreed with Sales.', 'status': 'Completed'},
      {'step': 'Supply Review', 'owner': 'Vikram Shah', 'dueDate': dOff(2), 'output': 'Constrained supply plan', 'notes': 'Check Assembly Line overload and motor lead time.', 'status': 'In Progress'},
      {'step': 'Pre-S&OP Alignment', 'owner': 'Meera Nair', 'dueDate': dOff(5), 'output': 'Gap list and scenarios for decision', 'notes': '', 'status': 'Pending'},
      {'step': 'Executive S&OP', 'owner': 'Sanjay Patil', 'dueDate': dOff(9), 'output': 'Approved plan released to Make, Chain and Finance', 'notes': '', 'status': 'Pending'},
    ]),

    // ── Exceptions ─────────────────────────────────────────────────────
    'exceptions': coded('EXC-', [
      {'type': 'Material Shortage', 'entity': 'RM-1010 — Copper Wire 2.5 sq mm', 'detail': 'Shortfall of 65 KG against WO-8842 requirement', 'severity': 'High', 'owner': 'Rohan Iyer', 'raised': dOff(-3), 'status': 'Open'},
      {'type': 'Capacity Overload', 'entity': 'Assembly Line', 'detail': 'Planned load 46 hrs vs 48 hrs available — at breach', 'severity': 'Medium', 'owner': 'Vikram Shah', 'raised': dOff(-3), 'status': 'Open'},
      {'type': 'Late Vendor Delivery', 'entity': 'Volt Motors & Drives — Motor 2 HP 3-phase', 'detail': 'PO delivery running 6 days behind promised date', 'severity': 'High', 'owner': 'Meera Nair', 'raised': dOff(-2), 'status': 'Open'},
      {'type': 'Forecast Deviation', 'entity': 'FG-4002 — Centrifugal Pump PA-50', 'detail': 'Actual demand 8% below forecast for last month', 'severity': 'Low', 'owner': 'Anita Deshmukh', 'raised': dOff(-5), 'status': 'Under Review'},
      {'type': 'Work Order Delay', 'entity': 'WO-8840', 'detail': 'Running 2 days behind planned completion date', 'severity': 'Medium', 'owner': 'Vikram Shah', 'raised': dOff(-1), 'status': 'Open'},
      {'type': 'Resource Gap', 'entity': 'QC Inspectors', 'detail': '1 inspector short against required staffing', 'severity': 'Medium', 'owner': 'Sanjay Patil', 'raised': dOff(-6), 'status': 'Resolved'},
      {'type': 'Integration Failure', 'entity': 'EVT-19988 — PurchaseRequisitionCreated', 'detail': 'Chain purchase request (POST /data/docs/PR) returned HTTP 503 after 3 attempts', 'severity': 'High', 'owner': 'Rohan Iyer', 'raised': dOff(0), 'status': 'Open'},
    ]),

    // ── Integration hub ────────────────────────────────────────────────
    'events': _events(),
    'contracts': _contracts(),
    'recon': [
      {'code': 'RC-001', 'type': 'Plan vs Production', 'reference': 'WO-8838', 'compare': 'Planned order qty vs Make ProductionCompleted qty', 'planned': 15, 'actual': 15, 'owner': 'Vikram Shah', 'status': 'Matched'},
      {'code': 'RC-002', 'type': 'Plan vs Production', 'reference': 'WO-8840', 'compare': 'Planned order qty vs Make ProductionCompleted qty', 'planned': 8, 'actual': 6, 'owner': 'Vikram Shah', 'status': 'Exception'},
      {'code': 'RC-003', 'type': 'Plan vs Receipt', 'reference': 'PO-4504', 'compare': 'Planned purchase qty vs Chain GoodsReceived qty', 'planned': 200, 'actual': 100, 'owner': 'Meera Nair', 'status': 'Exception'},
      {'code': 'RC-004', 'type': 'Reservation vs Stock Ledger', 'reference': 'RM-1004 — Bearing 6205-2RS', 'compare': 'MRP reserved qty vs Chain stock ledger', 'planned': 440, 'actual': 420, 'owner': 'Rohan Iyer', 'status': 'Exception'},
      {'code': 'RC-005', 'type': 'Forecast vs Sales', 'reference': 'FG-4001 — last month', 'compare': 'Approved forecast vs Retail/Sales actuals', 'planned': 42, 'actual': 38, 'owner': 'Anita Deshmukh', 'status': 'Matched'},
      {'code': 'RC-006', 'type': 'Cost Outlook vs Budget', 'reference': 'BUD-Q4 Plan Outlook', 'compare': 'Plan cost outlook vs Finance budget read model', 'planned': 4850000, 'actual': 4850000, 'owner': 'Sanjay Patil', 'status': 'Matched'},
    ],

    // ── Administration ─────────────────────────────────────────────────
    'audit': _audit(),
    'users': coded('U-', [
      {'name': 'Anita Deshmukh', 'email': 'anita.deshmukh@impacgo.com', 'mobile': '98765 43201', 'role': 'Supply Chain Manager', 'plant': kPlants[1], 'lastLogin': 'Today', 'status': 'Active'},
      {'name': 'Vikram Shah', 'email': 'vikram.shah@impacgo.com', 'mobile': '98765 43202', 'role': 'Production Scheduler', 'plant': kPlants[1], 'lastLogin': 'Today', 'status': 'Active'},
      {'name': 'Rohan Iyer', 'email': 'rohan.iyer@impacgo.com', 'mobile': '98765 43203', 'role': 'Materials Planner', 'plant': kPlants[0], 'lastLogin': 'Yesterday', 'status': 'Active'},
      {'name': 'Meera Nair', 'email': 'meera.nair@impacgo.com', 'mobile': '98765 43204', 'role': 'Procurement Analyst', 'plant': kPlants[2], 'lastLogin': 'Yesterday', 'status': 'Active'},
      {'name': 'Sanjay Patil', 'email': 'sanjay.patil@impacgo.com', 'mobile': '98765 43205', 'role': 'Plant Manager (Read-only)', 'plant': kPlants[1], 'lastLogin': '3 days ago', 'status': 'Active'},
      {'name': 'Kavya Rao', 'email': 'kavya.rao@impacgo.com', 'mobile': '98765 43206', 'role': 'Demand Planner', 'plant': kPlants[0], 'lastLogin': '2 weeks ago', 'status': 'Inactive'},
    ]),
    'workflows': coded('AW-', [
      {'name': 'Sales Forecast', 'chain': 'Demand Planner → Supply Chain Manager', 'threshold': 0, 'sla': 24, 'status': 'Active'},
      {'name': 'Purchase Suggestion', 'chain': 'Materials Planner → Supply Chain Manager', 'threshold': 100000, 'sla': 24, 'status': 'Active'},
      {'name': 'Manufacturing Suggestion', 'chain': 'Production Scheduler → Supply Chain Manager', 'threshold': 0, 'sla': 12, 'status': 'Active'},
      {'name': 'MPS Plan', 'chain': 'Production Scheduler → Supply Chain Manager → Plant Manager', 'threshold': 0, 'sla': 48, 'status': 'Active'},
      {'name': 'Scenario Adoption', 'chain': 'Supply Chain Manager → Plant Manager', 'threshold': 500000, 'sla': 72, 'status': 'Active'},
    ]),
    'companies': coded('CO-', [
      {'company': kCompanies[0], 'country': 'India', 'currency': 'INR', 'plants': 3, 'status': 'Active'},
      {'company': kCompanies[1], 'country': 'United States', 'currency': 'USD', 'plants': 1, 'status': 'Active'},
      {'company': kCompanies[2], 'country': 'UAE', 'currency': 'AED', 'plants': 0, 'status': 'Active'},
    ]),
    'plants': coded('PL-', [
      {'plant': kPlants[0], 'company': kCompanies[0], 'location': 'Bengaluru, Karnataka', 'workCenters': 1, 'status': 'Active'},
      {'plant': kPlants[1], 'company': kCompanies[0], 'location': 'Pune, Maharashtra', 'workCenters': 3, 'status': 'Active'},
      {'plant': kPlants[2], 'company': kCompanies[0], 'location': 'Chennai, Tamil Nadu', 'workCenters': 2, 'status': 'Active'},
      {'plant': kPlants[3], 'company': kCompanies[1], 'location': 'Austin, Texas', 'workCenters': 0, 'status': 'Active'},
    ]),
  };
}

String _t(int minutesAgo) =>
    DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now().subtract(Duration(minutes: minutesAgo)));

List<Rec> _events() {
  // Outbound: Plan calls the module's API. Inbound: Plan reads it (API or shared table); the ERP has no event bus yet.
  Rec e(int id, String name, String dir, String src, String tgt, String doc, int attempts, String status, int minAgo,
          {String endpoint = '', String error = ''}) =>
      {
        'code': 'EVT-$id',
        'event': name,
        'direction': dir,
        'source': src,
        'target': tgt,
        'document': doc,
        'endpoint': endpoint.isEmpty ? ErpApi.defaultFor(dir == 'Outbound' ? tgt : src) : endpoint,
        'idempotencyKey': '$doc-$name',
        'attempts': attempts,
        'status': status,
        'time': _t(minAgo),
        'correlationId': 'CORR-${400000 + id}',
        'error': error,
      };
  return [
    e(19993, 'PlannedOrderReleased', 'Outbound', 'Plan', 'Make', 'WO-8844', 1, 'Success', 12, endpoint: ErpApi.makeReleasePlan),
    e(19992, 'SalesOrderConfirmed', 'Inbound', 'Sales/CRM', 'Plan', 'SO-20421', 1, 'Success', 35, endpoint: ErpApi.makeSalesOrders),
    e(19991, 'PurchaseRequisitionCreated', 'Outbound', 'Plan', 'Chain', 'PS-003', 1, 'Success', 64, endpoint: ErpApi.chainPurchaseRequest),
    e(19990, 'InventoryAdjusted', 'Inbound', 'Chain', 'Plan', 'ADJ-7742', 1, 'Success', 95, endpoint: ErpApi.chainStock),
    e(19989, 'ProductionCompleted', 'Inbound', 'Make', 'Plan', 'WO-8838', 1, 'Success', 140, endpoint: ErpApi.makeWorkOrders),
    e(19988, 'PurchaseRequisitionCreated', 'Outbound', 'Plan', 'Chain', 'PS-004', 3, 'Failed', 190,
        endpoint: ErpApi.chainPurchaseRequest, error: 'HTTP 503 from Chain /data/docs/PR (dependency unavailable)'),
    e(19987, 'TransferRequested', 'Outbound', 'Plan', 'Chain', 'ST-002', 2, 'Retry Pending', 230,
        endpoint: ErpApi.chainTransfer, error: 'Timeout after 30s — retry scheduled'),
    e(19986, 'GoodsReceived', 'Inbound', 'Chain', 'Plan', 'GRN-3391', 1, 'Success', 320, endpoint: ErpApi.chainReceipts),
    e(19985, 'RetailSalesDaily', 'Inbound', 'Retail', 'Plan', 'POS-DAILY-1208', 1, 'Reconciliation Required', 410,
        endpoint: ErpApi.retailSales, error: 'POS total differs from Chain stock ledger by 4 units'),
    e(19984, 'ShiftPatternChanged', 'Inbound', 'HRMS', 'Plan', 'SF-002', 1, 'Success', 520, endpoint: ErpApi.hrmsShifts),
    e(19983, 'MPSFirmed', 'Outbound', 'Plan', 'Make', 'MPS-001', 1, 'Success', 610, endpoint: ErpApi.makeCreatePlan),
    e(19982, 'WorkforceRequestRaised', 'Outbound', 'Plan', 'HRMS', 'RS-003', 5, 'Dead Letter', 700,
        endpoint: ErpApi.hrmsJobOpening, error: 'HRMS validation failed (422): department missing'),
    e(19981, 'MachineDowntimeLogged', 'Inbound', 'Make', 'Plan', 'DT-2210', 1, 'Success', 820, endpoint: ErpApi.makeDowntime),
    e(19980, 'BudgetRead', 'Inbound', 'Finance', 'Plan', 'BUD-Q4', 1, 'Success', 900, endpoint: ErpApi.financeBudgets),
    e(19979, 'ItemMasterRead', 'Inbound', 'Make', 'Plan', 'FG-4003', 1, 'Success', 1100, endpoint: ErpApi.makeItems),
    e(19978, 'ForecastApproved', 'Outbound', 'Plan', 'Reporting', 'FC-001', 1, 'Success', 1300, endpoint: ErpApi.planInternal),
  ];
}

List<Rec> _contracts() {
  Rec k(int n, String name, String src, String tgt, String purpose, String trigger, String endpoint, String mapping,
      String workflow, String rule, String accounting, String inventory, String idem, String recon, String owner, String sla,
      {String status = 'Active', String reports = 'Integration Monitor · Event log'}) {
    return {
      'code': 'IC-${n.toString().padLeft(3, '0')}',
      'name': name,
      'source': src,
      'target': tgt,
      'purpose': purpose,
      'trigger': trigger,
      'endpoint': endpoint,
      'mapping': mapping,
      'workflow': workflow,
      'businessRule': rule,
      'accounting': accounting,
      'inventory': inventory,
      'security': ErpApi.securityFor(src == 'Plan' ? tgt : src),
      'idempotency': idem,
      'retry': 'Plan outbox: exponential backoff, 5 attempts, then dead-letter queue',
      'audit': 'Correlation ID, payload hash, status history, retries',
      'reconciliation': recon,
      'reports': reports,
      'owner': owner,
      'sla': sla,
      'status': status,
    };
  }

  return [
    k(1, 'Confirmed Sales Orders → Demand Signals', 'Sales/CRM', 'Plan', 'Feed confirmed customer demand into forecast netting and MPS.', 'API',
        '${ErpApi.makeSalesOrders} (sales orders are Chain documents, scm_sales_orders)', 'sales order line item → signal.item; qty → signal.qty; delivery date → signal.dueDate', 'None',
        'Only confirmed lines create demand; cancelled orders consume the signal.', 'None — Plan does not post', 'Creates demand, no stock movement',
        'sales order number', 'Forecast vs Sales', 'Anita Deshmukh', '15 min'),
    k(2, 'Retail POS Sales → Demand Sensing', 'Retail', 'Plan', 'Use POS sell-through to sense demand and replenish stores.', 'Batch',
        '${ErpApi.retailMovements}?since= (scope stock:read) · ${ErpApi.retailSales} (scope sales:read)',
        'movement kind pos_sale / pos_return: qty_delta by item, store, day → signal.qty; sales/summary totals → reconciliation', 'None',
        'Returns are netted (pos_return); resume from the last occurred_at processed.', 'None — Plan does not post', 'Read only',
        'since = last occurred_at processed', 'POS vs stock ledger', 'Anita Deshmukh', '1 hour'),
    k(3, 'Retail Store Stock ← Retail', 'Retail', 'Plan', 'Stock on hand per store for replenishment.', 'API',
        '${ErpApi.retailStock}?warehouse_id=&q= (scope stock:read) · GET /api/v1/gateway/stores', 'stock qty per item and warehouse → replenish.onHand; store → location', 'None',
        'Store names come from the gateway, not typed in Plan.', 'None', 'Read only', 'Read — idempotent by nature', 'POS vs stock ledger', 'Rohan Iyer', '15 min'),
    k(4, 'Inventory On-hand ← Chain / Make', 'Chain', 'Plan', 'Current stock and reservations used by MRP and ATP.', 'API',
        '${ErpApi.chainStock} (Make) · scm_bins.actual_qty (Chain)', 'stock balance qty → onHand; reservation qty → committed', 'None',
        'Known gap: Chain reads on-hand from scm_bins and Make from scm_stock_balances, so the two can differ until one stock model is agreed.', 'None', 'Read only; reservations owned by Make/Chain',
        'Read — idempotent by nature', 'Reservation vs stock ledger', 'Rohan Iyer', '15 min'),
    k(5, 'Goods Receipt → Open PO Coverage', 'Chain', 'Plan', 'Close supply gaps when material is received.', 'API',
        '${ErpApi.chainReceipts} (Chain creates the GRN with POST /data/docs/PO/{number}/receive)', 'GRN line → openPO received qty; PO number → openPO.code', 'None',
        'Partial receipts keep the PO open.', 'Finance posts the receipt; Plan only reads status', 'Receipt increases on-hand',
        'GRN number', 'Plan vs receipt', 'Meera Nair', '15 min'),
    k(6, 'BOM, Routing & Work Centers ← Make', 'Make', 'Plan', 'Bills of material, routings, work centres, machines and shifts used for explosion and capacity.', 'API',
        'GET /api/mfg/boms · /routings · /work-centers · /machines', 'bom line component → requirement; routing operation time → load hours; work centre → capacity row', 'None',
        'Only active BOM versions are used; a draft version (for example FG-4002 v2) is ignored.', 'None', 'Read only', 'Read — version stamped', 'Plan vs production', 'Vikram Shah', '30 min'),
    k(7, 'Production Completion → Plan vs Actual', 'Make', 'Plan', 'Compare plan to execution and close schedule slots.', 'API',
        '${ErpApi.makeWorkOrders} · ${ErpApi.makeDowntime}', 'work order completed qty → recon.actual; status → schedule.status', 'None',
        'Scrap and rework quantities reported separately.', 'Make posts WIP / FG / variance to Finance', 'Finished goods receipt owned by Make',
        'work order number', 'Plan vs production', 'Vikram Shah', '15 min'),
    k(8, 'Planned Order Release → Make', 'Plan', 'Make', 'Send approved manufacturing suggestions and firmed MPS to Make as a production plan, then release it to work orders.', 'API',
        '${ErpApi.makeCreatePlan} → POST …/{id}/submit → …/approve → ${ErpApi.makeReleasePlan}', 'suggMfg.item → plan line item; qty → qty; dueDate → required date; workCenter → work centre',
        'Plan approval (Production Scheduler → Supply Chain Manager), then Make approval: submit → approve → release',
        'Make already holds its own production plans, MRP and capacity check; Plan feeds them and does not duplicate the work-order step.', 'None — Make posts material issue, WIP, labour, overhead', 'Make reserves material',
        'plan number', 'Plan vs production', 'Vikram Shah', '5 min'),
    k(9, 'Purchase Requisition → Chain', 'Plan', 'Chain', 'Send approved material needs to purchasing.', 'API',
        '${ErpApi.chainPurchaseRequest} then POST /data/docs/PR/{number}/approve', 'suggPurchase.item → line item code; qty → qty; vendor → supplier code (core_suppliers); requiredBy → required date',
        'Approval: Materials Planner → Supply Chain Manager',
        'Requisitions above the approval threshold need a second approver. Do not also use Make\'s create-purchase-requests for the same shortage.', 'None — Chain/Finance own PO and AP', 'None until receipt',
        'document number (saved by number, so a retry rewrites the same PR)', 'Plan vs receipt', 'Meera Nair', '5 min'),
    k(10, 'Stock Transfer & Replenishment → Chain', 'Plan', 'Chain', 'Move finished goods from the finished-goods warehouse to stores.', 'API',
        '${ErpApi.chainTransfer} then POST /data/docs/TR/{number}/approve · /dispatch · /receive', 'replenish.location → to warehouse; suggested qty → qty; source → from warehouse', 'Approval: Supply Chain Manager',
        'Never below store minimum; never above max.', 'None', 'Transfer out / in owned by Chain',
        'transfer number', 'Reservation vs stock ledger', 'Rohan Iyer', '10 min'),
    k(11, 'Shifts & Attendance ← HRMS', 'HRMS', 'Plan', 'Working calendar and headcount by shift for finite capacity.', 'API',
        '${ErpApi.hrmsShifts} · GET /api/shifts/current-assignments (shared tables hcm_shifts, hcm_shift_assignments, hcm_attendance_records)', 'shift hours × assigned employees → available hrs; holiday → non-working day', 'None',
        'Approved leave is netted from headcount. HRMS owns the employee master.', 'None', 'None', 'shift code', 'Resource gap', 'Sanjay Patil', '1 hour'),
    k(12, 'Workforce Request → HRMS', 'Plan', 'HRMS', 'Raise a hiring need when crew requirement exceeds the people on a shift.', 'API',
        ErpApi.hrmsJobOpening, 'resource gap → job opening (role, headcount, department)', 'HRMS recruitment approval',
        'Raised only for a gap that persists beyond the frozen fence.', 'None', 'None', 'resource code', 'Resource gap', 'Sanjay Patil', '1 day', status: 'Draft'),
    k(13, 'Budget Outlook ← Finance', 'Finance', 'Plan', 'Read the budget and ledger lines the cost outlook is compared with.', 'Schedule',
        '${ErpApi.financeBudgets} · GET /api/fin/budgets/ledger-lines (daily 22:00)', 'budget line by period and cost centre → outlook comparison', 'None',
        'Read only: Plan never creates journals, budgets or ledger entries.', 'None — Plan does not post to the ledger', 'None',
        'period + cost_centre', 'Cost outlook vs budget', 'Sanjay Patil', '1 day'),
    k(14, 'Item Master ← Make / Chain', 'Make', 'Plan', 'Keep item, unit and lead-time data in step with the item master.', 'API',
        '${ErpApi.makeItems} · GET /api/mfg/suppliers · /warehouses (core_items, core_suppliers, core_warehouses are shared with Chain)', 'item code → item.code; purchase / manufacturing lead → planning lead time', 'None',
        'Plan holds no private copy of the item master. Items are created in Chain (PUT /data/items/{code}), not in Make or Plan.', 'None', 'None', 'item code', 'None', 'Rohan Iyer', '15 min', status: 'Draft'),
  ];
}

List<Rec> _audit() {
  Rec a(int minAgo, String actor, String action, String entity, String module, String ip) => {
        'code': 'AL-${9000 + minAgo}',
        'ts': _t(minAgo),
        'actor': actor,
        'action': action,
        'entity': entity,
        'module': module,
        'ip': ip,
      };
  return [
    a(40, 'Anita Deshmukh', 'Ran MRP', 'MRP-2026-072', 'Material Requirement Planning', '103.21.9.44'),
    a(95, 'Anita Deshmukh', 'Approved purchase suggestion', 'Panel Enclosure IP55 — 30 units', 'Material Requirement Planning', '103.21.9.61'),
    a(180, 'Vikram Shah', 'Firmed MPS plan', 'FG-4001 · current month', 'Master Production Scheduling', '103.21.9.51'),
    a(260, 'Anita Deshmukh', 'Approved sales forecast', 'FG-4001 · current month', 'Demand Planning', '103.21.9.12'),
    a(400, 'System', 'Flagged capacity exception', 'Assembly Line', 'Exception Management', '—'),
    a(520, 'Vikram Shah', 'Scheduled work order', 'WO-8842', 'Production Scheduling', '103.21.9.44'),
    a(700, 'Rohan Iyer', 'Reviewed vendor lead time', 'Volt Motors & Drives', 'Procurement Planning', '103.21.9.70'),
    a(900, 'System', 'Received integration event', 'ProductionCompleted · WO-8838', 'Integration Hub', '—'),
  ];
}

Map<String, dynamic> defaultSettings() => {
      'planningHorizonDays': 90,
      'frozenFenceDays': 7,
      'slushyFenceDays': 30,
      'defaultForecastModel': 'Exponential Smoothing',
      'forecastBucket': 'Monthly',
      'lotSizing': 'Lot-for-Lot',
      'safetyStockMethod': 'Fixed quantity',
      'nearCapacityPct': 85,
      'overloadPct': 90,
      'lowAccuracyPct': 75,
      'autoMrp': 'Weekly — Monday 06:00',
      'netChange': true,
      'includeForecastInMrp': true,
      'consumeForecast': true,
      'autoPublishApproved': true,
      'purchaseApprovalThreshold': 100000,
      'exceptionLateDays': 2,
      'syncSales': true,
      'syncRetail': true,
      'syncChain': true,
      'syncMake': true,
      'syncHrms': true,
      'publishFinance': true,
      'retryAttempts': 5,
      'backoff': 'Exponential',
      'planningBucket': 'Week',
      'demandFenceDays': 7,
      'planningFenceDays': 30,
      'serviceLevelTarget': 95,
      'workingDays': 'Mon–Sat',
      'currency': 'INR',
      'numberingStyle': 'Prefix + 3 digits (DS-001)',
    };

/// Levels per screen (`kRbacCols` order): N none, V view, E edit, A approve.
List<Rec> defaultRbac() => [
      {'role': 'Supply Chain Manager', 'vals': ['A', 'A', 'A', 'A', 'A', 'A', 'A', 'A', 'A', 'A', 'A', 'A', 'A', 'A']},
      {'role': 'Demand Planner', 'vals': ['V', 'A', 'V', 'V', 'N', 'V', 'N', 'V', 'E', 'V', 'V', 'N', 'N', 'N']},
      {'role': 'Materials Planner', 'vals': ['V', 'V', 'A', 'E', 'V', 'A', 'E', 'V', 'E', 'E', 'V', 'V', 'N', 'N']},
      {'role': 'Production Scheduler', 'vals': ['V', 'V', 'V', 'V', 'E', 'N', 'V', 'A', 'E', 'V', 'E', 'N', 'N', 'N']},
      {'role': 'Procurement Analyst', 'vals': ['V', 'N', 'V', 'N', 'N', 'V', 'E', 'N', 'V', 'V', 'V', 'N', 'N', 'N']},
      {'role': 'Plant Manager (Read-only)', 'vals': ['V', 'V', 'V', 'V', 'V', 'V', 'V', 'V', 'V', 'V', 'V', 'V', 'N', 'N']},
    ];

List<Rec> seedNotifications() => [
      {'id': 'N1', 'title': '5 material shortages need action', 'body': 'MRP-2026-072 found shortages for RM-1010, RM-1003 and RM-1012.', 'time': '40 min ago', 'read': false, 'view': 'mrp'},
      {'id': 'N2', 'title': 'Purchase requisition failed to send', 'body': 'EVT-19988 to Chain returned HTTP 503 after 3 attempts.', 'time': '3 hours ago', 'read': false, 'view': 'integration'},
      {'id': 'N3', 'title': 'Assembly Line at capacity', 'body': '46 of 48 hours planned this week.', 'time': '5 hours ago', 'read': false, 'view': 'capacity'},
      {'id': 'N4', 'title': 'Forecast awaiting approval', 'body': 'FG-4002 Centrifugal Pump PA-50 — next month.', 'time': 'Yesterday', 'read': true, 'view': 'approvals'},
    ];
