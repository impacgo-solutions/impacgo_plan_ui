import '../core/utils/formatters.dart';
import 'plan_core.dart';
import 'plan_entities.dart';

/// Demo rows for the extension layer. Item, supplier, warehouse, work-centre
/// and shift names are the Make / Chain masters; every quantity, date and
/// document number is a plan demo value (see ERP_ALIGNMENT.md).

Rec _i(String code, Rec rest) => {'item': code, 'name': itemName(code), ...rest};

List<Rec> _coded(String prefix, List<Rec> rows) => [
      for (var i = 0; i < rows.length; i++) {'code': '$prefix${(i + 1).toString().padLeft(3, '0')}', ...rows[i]}
    ];

/// Values for the extra fields on the base entities, cycled by row.
void enrichSeed(Map<String, List<Rec>> d) {
  void fill(String e, Map<String, List<Object?>> pools, {void Function(Rec r, int i)? derive}) {
    final rows = d[e];
    if (rows == null) return;
    for (var i = 0; i < rows.length; i++) {
      pools.forEach((k, v) => rows[i].putIfAbsent(k, () => v[i % v.length]));
      derive?.call(rows[i], i);
    }
  }

  String uomOf(Rec r) => itemOf('${r['item']}')?.uom ?? 'PCS';

  fill('signals', {
    'confirmFlag': ['Confirmed', 'Confirmed', 'Tentative'],
    'soLine': ['10', '20', '10', '30'],
    'plant': [kPlants[1], kPlants[1], kPlants[0]],
    'createdBy': kOwners,
  }, derive: (r, i) => r['uom'] = uomOf(r));
  fill('models', {
    'params': ['Window 3 months', 'Alpha 0.4, trend off', 'Window 12 months, OLS', 'Manual input by sales', 'Season length 12', 'Gradient boosting, 90-day features'],
    'lastTrained': [dOff(-6), dOff(-6), dOff(-20), dOff(-40), dOff(-6), dOff(-90)],
    'itemsCovered': [3, 3, 2, 1, 2, 0],
    'horizon': ['3 months', '6 months', '6 months', '1 month', '12 months', '3 months'],
  });
  fill('forecasts', {
    'overrideQty': [null, 28, null, 30, null, null],
    'overrideReason': ['', 'Customer pulled forward an order', '', 'Marketing campaign', '', ''],
    'approvedBy': ['Anita Deshmukh', 'Vikram Shah', 'Anita Deshmukh', null, null, null],
    'approvedAt': [dOff(-8), dOff(-8), dOff(-8), null, null, null],
    'location': [kPlants[1]],
    'version': ['v3', 'v3', 'v3', 'v4', 'v4', 'v4'],
  });
  fill('seasonal', {
    'monthlyIndices': ['0.8, 0.8, 1.0, 1.3, 1.4, 1.3, 1.0, 0.9, 0.9, 0.9, 0.8, 0.9', '0.9, 0.9, 0.9, 1.0, 1.0, 1.1, 1.2, 1.2, 1.1, 1.0, 0.9, 0.9'],
    'appliesTo': ['Item'],
  });
  fill('accuracy', {
    'mape': [8, 12, 6, 15, 10, 9],
    'trackingSignal': [0.6, -1.2, 0.3, 2.1, -0.4, 0.8],
    'modelUsed': ['Exponential Smoothing', 'Seasonal Index Model', 'Moving Average (3-Month)'],
  });
  fill('mrpRuns', {
    'plant': [kPlants[1]],
    'demandSet': ['Confirmed orders + approved forecast'],
    'duration': ['38 s', '41 s', '35 s'],
    'paramSnapshot': ['Horizon 90 days, net-change, safety stock on, frozen fence 7 days'],
    'errorLog': [''],
  });
  fill('shortages', {
    'peggedTo': ['WO-8844 / SO-20418', 'FG-4001 plan', 'SO-20421', 'Forecast FC-002', 'MPS-001'],
    'prefSupplier': ['Volt Motors & Drives', 'Volt Motors & Drives', 'Bharat Steel Traders', 'Precision Castings Co.', 'Fastline Fasteners'],
    'action': ['Purchase Requisition', 'Purchase Requisition', 'Purchase Requisition', 'Expedite', 'Expedite'],
  }, derive: (r, i) => r['leadTime'] = itemOf('${r['item']}')?.leadTime ?? 7);
  fill('suggPurchase', {
    'lotRule': ['Fixed order qty', 'Lot-for-lot', 'Multiple of', 'Min / Max'],
    'moq': [10, 5, 10, 20, 50],
    'rateSource': ['Last PO', 'Supplier quote', 'Item master'],
    'prNumber': ['', '', 'PR-0412', 'PR-0413', 'PR-0414'],
  }, derive: (r, i) {
    r['uom'] = uomOf(r);
    final need = parseAnyDate(r['requiredBy']);
    final lead = itemOf('${r['item']}')?.leadTime ?? 7;
    if (need != null) r['orderBy'] = apiDate(need.subtract(Duration(days: lead)));
  });
  fill('suggMfg', {
    'bomVersion': ['v1'],
    'startDate': [dOff(1), dOff(0), dOff(2), dOff(3)],
    'componentAvail': ['Partial', 'Available', 'Short', 'Available'],
  }, derive: (r, i) => r['routing'] = 'RT-${r['item']}');
  fill('suggTransfer', {
    'transferNo': ['', 'TR-0217', 'TR-0218', ''],
    'inTransitQty': [0, 6, 0, 0],
  });
  fill('mps', {
    'projectedOnHand': [18, 14, 22, 9, 12],
    'safetyStock': [10, 8, 12, 8, 10],
    'firmFlag': ['Firm', 'Firm', 'Firm', 'Planned', 'Planned'],
    'makePlanNo': ['MPLAN-0031', 'MPLAN-0032', 'MPLAN-0033', '', ''],
    'plant': [kPlants[1]],
  });
  fill('atp', {
    'cumulativeAtp': [-24, -24, 6, 12, 18],
    'promiseDate': [dOff(14), dOff(21), dOff(10), dOff(16), dOff(24)],
  });
  fill('workCenters', {
    'efficiency': [88, 92, 85, 90, 94, 86],
    'machineCount': [2, 2, 1, 1, 1, 1],
    'calendar': ['Mon–Sat, General shift'],
    'setupTime': [25, 15, 20, 10, 5, 15],
    'costRate': [850, 620, 540, 700, 480, 560],
  });
  fill('machines', {
    'maintenanceDue': [dOff(6), dOff(14), dOff(21), dOff(9), dOff(30), dOff(18), dOff(11)],
    'downtimeHrs': [6, 2, 9, 1, 4, 3, 5],
    'oee': [78, 84, 72, 88, 81, 76, 83],
  });
  fill('resources', {
    'shift': [kShifts[0], kShifts[0], kShifts[1]],
    'period': [monthLabel(0)],
    'jobOpeningNo': ['', 'JO-2026-014', '', ''],
  });
  fill('shifts', {
    'startTime': ['09:00', '17:30'],
    'endTime': ['17:30', '02:00'],
    'breakMin': [45, 45],
    'overtimeLimit': [8, 6],
  });
  fill('invPolicies', {
    'lotRule': ['Fixed order qty', 'Lot-for-lot', 'Min / Max'],
    'moq': [10, 5, 20, 50],
    'orderMultiple': [5, 1, 10],
    'serviceTarget': [98, 95, 92],
    'reviewPeriod': [7, 14, 7],
    'xyz': ['X', 'Y', 'Z', 'X'],
  });
  fill('replenish', {
    'inTransit': [0, 6, 0, 10, 0],
    'reserved': [1, 2, 0, 3, 1],
    'lastSaleDate': [dOff(-1), dOff(-2), dOff(-1), dOff(-3), dOff(-1)],
    'transferNo': ['', 'TR-0217', 'TR-0218', '', ''],
  });
  fill('vendorPlan', {
    'plannedSpend': [185000, 96000, 274000, 41000, 36000, 22000],
    'capacityLimit': [8, 6, 5, 10, 4, 4],
    'preferredFor': ['RM-1001, RM-1006, RM-1012', 'RM-1002', 'RM-1003, RM-1010', 'RM-1004, RM-1005', 'Galvanizing (job work)', 'Powder coating (job work)'],
  });
  fill('openPOs', {
    'coverage': ['SH-004', 'SH-003', 'SH-001', 'SH-005', 'SH-002'],
    'expedite': ['No', 'Yes', 'No', 'No', 'Yes'],
    'lastFollowUp': [dOff(-2), dOff(-1), dOff(-3), dOff(-1), dOff(0)],
  }, derive: (r, i) {
    final p = parseAnyDate(r['promised']);
    if (p != null) r['needBy'] = apiDate(p.subtract(const Duration(days: 1)));
  });
  fill('schedDaily', {
    'startTime': ['09:00', '09:00', '10:30', '13:00', '09:00'],
    'endTime': ['13:00', '12:30', '15:30', '17:30', '17:30'],
    'operation': ['OP-50 Assembly', 'OP-40 Powder coat', 'OP-10 Cutting', 'OP-50 Assembly', 'OP-20 Turning'],
    'machine': ['MC-005', 'MC-004', 'MC-007', 'MC-005', 'MC-001'],
    'setup': [20, 30, 15, 20, 25],
    'operators': [3, 2, 2, 3, 2],
  });
  fill('calEvents', {
    'plant': [kPlants[1]],
    'affects': ['All work centres', 'Assembly Line', 'Bharat Steel Traders', 'CNC Machining'],
    'workingDay': ['Working', 'Working', 'Non-working', 'Working'],
  }, derive: (r, i) => r['endDate'] = r['date']);
  fill('scenarios', {
    'baseline': ['v3 baseline'],
    'revenueImpact': [420000, -180000, 260000, 0, 120000],
    'inventoryImpact': [85000, -40000, 60000, 0, 30000],
    'adoptedBy': ['Anita Deshmukh', null, null, null, null],
    'adoptedAt': [dOff(-4), null, null, null, null],
  });
  fill('exceptions', {
    'dueDate': [dOff(2), dOff(3), dOff(1), dOff(5), dOff(4), dOff(6)],
    'resolutionNote': [''],
    'linkedDoc': ['SH-001', 'PO-4502', 'WO-8844', 'RC-004', 'EVT-19988', 'RS-003'],
    'slaBreach': ['No', 'No', 'Yes', 'No', 'No', 'No'],
    'autoRaised': ['Yes', 'Yes', 'No', 'Yes', 'Yes', 'No'],
  });
}

/// Rows for the new entities.
Map<String, List<Rec>> buildExtSeed() {
  final fg = 'Finished Goods (WH-FG)', str = 'Main Stores (WH-STR)', bonded = 'Bonded Stores (WH-STR2)';
  final mum = 'Mumbai Retail Store', del = 'Delhi Retail Store', hyd = 'Hyderabad Retail Store';
  return {
    // ── Demand ──────────────────────────────────────────────────────
    'demandNet': _coded('DN-', [
      _i('FG-4001', {'period': monthLabel(0), 'forecast': 45, 'confirmed': 28, 'consumed': 20, 'rule': 'Both 7 days', 'status': 'Netted'}),
      _i('FG-4002', {'period': monthLabel(0), 'forecast': 26, 'confirmed': 22, 'consumed': 16, 'rule': 'Forward 7 days', 'status': 'Netted'}),
      _i('FG-4003', {'period': monthLabel(0), 'forecast': 38, 'confirmed': 21, 'consumed': 15, 'rule': 'Both 7 days', 'status': 'Netted'}),
      _i('FG-4002', {'period': monthLabel(1), 'forecast': 28, 'confirmed': 10, 'consumed': 0, 'rule': 'Both 7 days', 'status': 'Pending'}),
      _i('FG-4001', {'period': monthLabel(1), 'forecast': 48, 'confirmed': 8, 'consumed': 0, 'rule': 'Backward 7 days', 'status': 'Pending'}),
    ]),
    'promos': _coded('PM-', [
      {'name': 'Summer cooling campaign', 'target': 'FG-4001', 'start': dOff(10), 'end': dOff(40), 'upliftPct': 18, 'channel': 'Retail', 'status': 'Planned'},
      {'name': 'Distributor volume scheme', 'target': 'Finished goods', 'start': dOff(-5), 'end': dOff(25), 'upliftPct': 8, 'channel': 'Distributor', 'status': 'Active'},
      {'name': 'Year-end project push', 'target': 'FG-4003', 'start': dOff(-60), 'end': dOff(-30), 'upliftPct': 12, 'channel': 'Direct', 'status': 'Completed'},
    ]),

    // ── MRP ─────────────────────────────────────────────────────────
    'plannedOrders': _coded('PL-', [
      _i('RM-1003', {'type': 'Buy', 'qty': 20, 'start': dOff(-11), 'due': dOff(3), 'fence': 'Frozen', 'pegging': 'FG-4002 MPS, SO-20421', 'status': 'Firmed'}),
      _i('RM-1010', {'type': 'Buy', 'qty': 70, 'start': dOff(-2), 'due': dOff(5), 'fence': 'Frozen', 'pegging': 'FG-4003 MPS', 'status': 'Planned'}),
      _i('SA-2001', {'type': 'Make', 'qty': 35, 'start': dOff(1), 'due': dOff(4), 'fence': 'Slushy', 'pegging': 'FG-4001 MPS', 'status': 'Planned'}),
      _i('FG-4002', {'type': 'Make', 'qty': 26, 'start': dOff(2), 'due': dOff(5), 'fence': 'Slushy', 'pegging': 'SO-20421, forecast FC-002', 'status': 'Firmed'}),
      _i('FG-4001', {'type': 'Move', 'qty': 20, 'start': dOff(3), 'due': dOff(6), 'fence': 'Liquid', 'pegging': 'Mumbai Retail Store', 'status': 'Planned'}),
      _i('FG-4003', {'type': 'Make', 'qty': 38, 'start': dOff(4), 'due': dOff(10), 'fence': 'Liquid', 'pegging': 'MPS-003', 'status': 'Released'}),
    ]),
    'actionMsgs': _coded('AM-', [
      _i('RM-1012', {'document': 'PO-4502', 'message': 'Expedite', 'currentDate': dOff(7), 'proposedDate': dOff(4), 'reason': 'Needed for FG-4003 build on ${dOff(6)}', 'status': 'Open'}),
      _i('RM-1003', {'document': 'PO-4505', 'message': 'Expedite', 'currentDate': dOff(9), 'proposedDate': dOff(3), 'reason': 'Motor shortage blocks FG-4002', 'status': 'Open'}),
      _i('RM-1001', {'document': 'PO-4507', 'message': 'De-expedite', 'currentDate': dOff(4), 'proposedDate': dOff(12), 'reason': 'Stock is above maximum', 'status': 'Open'}),
      _i('RM-1005', {'document': 'PO-4509', 'message': 'Cancel', 'currentDate': dOff(8), 'proposedDate': null, 'reason': 'Demand fell after forecast revision', 'status': 'Dismissed'}),
      _i('SA-2002', {'document': 'WO-8845', 'message': 'Reschedule in', 'currentDate': dOff(6), 'proposedDate': dOff(3), 'reason': 'Welding Bay has free hours', 'status': 'Done'}),
    ]),

    // ── MPS ─────────────────────────────────────────────────────────
    'roughCut': _coded('RC-', [
      {'period': monthLabel(0), 'workCenter': 'Assembly Line', 'loadHrs': 46, 'availHrs': 48},
      {'period': monthLabel(0), 'workCenter': 'CNC Machining', 'loadHrs': 150, 'availHrs': 176},
      {'period': monthLabel(0), 'workCenter': 'Paint Shop', 'loadHrs': 30, 'availHrs': 48},
      {'period': monthLabel(1), 'workCenter': 'Assembly Line', 'loadHrs': 52, 'availHrs': 48},
      {'period': monthLabel(1), 'workCenter': 'Testing & QC', 'loadHrs': 34, 'availHrs': 48},
    ]),
    'timeFences': _coded('TF-', [
      {'target': 'Finished goods (FG-)', 'demandFence': 7, 'planningFence': 30, 'frozenHorizon': 7, 'status': 'Active'},
      {'target': 'Sub-assemblies (SA-)', 'demandFence': 5, 'planningFence': 21, 'frozenHorizon': 3, 'status': 'Active'},
      {'target': 'FG-4001', 'demandFence': 10, 'planningFence': 35, 'frozenHorizon': 10, 'status': 'Draft'},
    ]),

    // ── Capacity ────────────────────────────────────────────────────
    'loadLevel': _coded('LL-', [
      {'workCenter': 'Assembly Line', 'week': 'Week of ${dOff(0)}', 'load': 96, 'move': 'WO-8841 FG-4001 x10: this week to next week', 'effect': '96% to 81%', 'status': 'Suggested'},
      {'workCenter': 'Assembly Line', 'week': 'Week of ${dOff(7)}', 'load': 108, 'move': 'WO-8846 FG-4003 x12: next week to ${dOff(14)} week', 'effect': '108% to 92%', 'status': 'Suggested'},
      {'workCenter': 'CNC Machining', 'week': 'Week of ${dOff(0)}', 'load': 85, 'move': 'No move needed', 'effect': 'Within threshold', 'status': 'Rejected'},
    ]),
    'maintWindows': _coded('MW-', [
      {'machine': 'MC-001 CNC Lathe', 'start': dOff(6), 'end': dOff(6), 'type': 'Planned', 'lostHrs': 4, 'ordersAffected': 1, 'status': 'Scheduled'},
      {'machine': 'MC-003 MIG Welder', 'start': dOff(14), 'end': dOff(14), 'type': 'Planned', 'lostHrs': 2, 'ordersAffected': 0, 'status': 'Scheduled'},
      {'machine': 'MC-005 Assembly Rig', 'start': dOff(-3), 'end': dOff(-3), 'type': 'Breakdown', 'lostHrs': 6, 'ordersAffected': 2, 'status': 'Completed'},
    ]),

    // ── Inventory ───────────────────────────────────────────────────
    'stockPos': _coded('SK-', [
      _i('RM-1001', {'warehouse': str, 'onHand': 1400, 'reserved': 180, 'inTransit': 0, 'quarantine': 0}),
      _i('RM-1001', {'warehouse': bonded, 'onHand': 600, 'reserved': 0, 'inTransit': 0, 'quarantine': 0}),
      _i('RM-1003', {'warehouse': str, 'onHand': 34, 'reserved': 20, 'inTransit': 0, 'quarantine': 0}),
      _i('RM-1004', {'warehouse': str, 'onHand': 420, 'reserved': 120, 'inTransit': 100, 'quarantine': 10}),
      _i('RM-1012', {'warehouse': str, 'onHand': 12, 'reserved': 8, 'inTransit': 0, 'quarantine': 0}),
      _i('FG-4001', {'warehouse': fg, 'onHand': 64, 'reserved': 30, 'inTransit': 6, 'quarantine': 0}),
      _i('FG-4003', {'warehouse': fg, 'onHand': 22, 'reserved': 8, 'inTransit': 0, 'quarantine': 2}),
      _i('FG-4002', {'warehouse': 'QC Hold (WH-QC)', 'onHand': 4, 'reserved': 0, 'inTransit': 0, 'quarantine': 4}),
    ]),
    'excessObs': _coded('EO-', [
      _i('RM-1006', {'onHand': 60, 'daysCover': 60, 'lastMovement': dOff(-25), 'value': 24600, 'action': 'Stop buying', 'status': 'Open'}),
      _i('RM-1001', {'onHand': 2000, 'daysCover': 44, 'lastMovement': dOff(-1), 'value': 156000, 'action': 'Transfer', 'status': 'Open'}),
      _i('RM-1005', {'onHand': 900, 'daysCover': 120, 'lastMovement': dOff(-40), 'value': 19800, 'action': 'Hold', 'status': 'Open'}),
    ]),
    'abcxyz': _coded('AX-', [
      _i('RM-1001', {'annualValue': 1230000, 'abc': 'A', 'variability': 12, 'xyz': 'X', 'recPolicy': 'Reorder point, weekly review'}),
      _i('RM-1003', {'annualValue': 1780000, 'abc': 'A', 'variability': 28, 'xyz': 'Y', 'recPolicy': 'Min / Max with safety stock'}),
      _i('RM-1004', {'annualValue': 520000, 'abc': 'B', 'variability': 18, 'xyz': 'X', 'recPolicy': 'Min / Max'}),
      _i('RM-1006', {'annualValue': 68000, 'abc': 'C', 'variability': 45, 'xyz': 'Z', 'recPolicy': 'Order on demand'}),
      _i('FG-4001', {'annualValue': 3100000, 'abc': 'A', 'variability': 22, 'xyz': 'Y', 'recPolicy': 'Make to forecast'}),
    ]),

    // ── Procurement ─────────────────────────────────────────────────
    'purchReqs': _coded('PRQ-', [
      _i('RM-1012', {'qty': 30, 'requiredBy': dOff(7), 'vendor': 'Bharat Steel Traders', 'planSource': 'PS-003', 'chainStatus': 'Converted', 'poNo': 'PO-4502'}),
      _i('RM-1002', {'qty': 50, 'requiredBy': dOff(10), 'vendor': 'Precision Castings Co.', 'planSource': 'PS-004', 'chainStatus': 'Converted', 'poNo': 'PO-4501'}),
      _i('RM-1010', {'qty': 70, 'requiredBy': dOff(5), 'vendor': 'Volt Motors & Drives', 'planSource': 'PS-001', 'chainStatus': 'Draft', 'poNo': ''}),
      _i('RM-1003', {'qty': 20, 'requiredBy': dOff(3), 'vendor': 'Volt Motors & Drives', 'planSource': 'PS-002', 'chainStatus': 'Approved', 'poNo': ''}),
    ]),
    'expedite': _coded('EX-', [
      {'po': 'PO-4505', 'itemName': 'Motor 2 HP 3-phase', 'promised': dOff(9), 'neededBy': dOff(3), 'action': 'Call vendor', 'owner': 'Meera Nair', 'status': 'In Progress'},
      {'po': 'PO-4502', 'itemName': 'Panel Enclosure IP55', 'promised': dOff(7), 'neededBy': dOff(4), 'action': 'Re-date', 'owner': 'Meera Nair', 'status': 'Open'},
      {'po': 'PO-4507', 'itemName': 'MS Sheet 2 mm', 'promised': dOff(5), 'neededBy': dOff(5), 'action': 'Alternate source', 'owner': 'Rohan Iyer', 'status': 'Done'},
    ]),
    'sourcing': _coded('SR-', [
      _i('RM-1003', {'supplier': 'Volt Motors & Drives', 'priority': 1, 'leadTime': 14, 'rate': 6850, 'moq': 5, 'splitPct': 100}),
      _i('RM-1001', {'supplier': 'Bharat Steel Traders', 'priority': 1, 'leadTime': 5, 'rate': 78, 'moq': 500, 'splitPct': 70}),
      _i('RM-1001', {'supplier': 'Precision Castings Co.', 'priority': 2, 'leadTime': 10, 'rate': 81, 'moq': 500, 'splitPct': 30}),
      _i('RM-1004', {'supplier': 'Fastline Fasteners', 'priority': 1, 'leadTime': 3, 'rate': 145, 'moq': 100, 'splitPct': 100}),
      _i('RM-1002', {'supplier': 'Precision Castings Co.', 'priority': 1, 'leadTime': 10, 'rate': 640, 'moq': 10, 'splitPct': 100}),
    ]),

    // ── Scheduling ──────────────────────────────────────────────────
    'unscheduled': _coded('US-', [
      _i('SA-2001', {'workOrder': 'WO-8844', 'qty': 35, 'due': dOff(4), 'priority': 'High', 'reason': 'CNC Machining is 85% loaded; waiting for free slot', 'status': 'Open'}),
      _i('FG-4002', {'workOrder': 'WO-8847', 'qty': 26, 'due': dOff(9), 'priority': 'Medium', 'reason': 'Motor 2 HP not yet received (PO-4505)', 'status': 'Open'}),
      _i('FG-4001', {'workOrder': 'WO-8848', 'qty': 12, 'due': dOff(12), 'priority': 'Low', 'reason': 'Outside the planning fence', 'status': 'Open'}),
    ]),

    // ── S&OP ────────────────────────────────────────────────────────
    'gapAnalysis': _coded('GA-', [
      {'family': 'Industrial Blowers', 'month': monthLabel(0), 'demandPlan': 55, 'supplyPlan': 55, 'resolution': 'Balanced', 'status': 'Done'},
      {'family': 'Industrial Blowers', 'month': monthLabel(1), 'demandPlan': 66, 'supplyPlan': 48, 'resolution': 'Add Saturday shift on Assembly Line or move 10 units to the following month', 'status': 'Open'},
      {'family': 'Centrifugal Pumps', 'month': monthLabel(1), 'demandPlan': 28, 'supplyPlan': 34, 'resolution': 'Hold the extra 6 as safety stock', 'status': 'In Progress'},
      {'family': 'Control Panels', 'month': monthLabel(1), 'demandPlan': 40, 'supplyPlan': 40, 'resolution': 'Balanced', 'status': 'Done'},
    ]),
    'meetingPack': _coded('MP-', [
      {'section': 'Agenda', 'topic': 'Review demand plan v4 against sales', 'owner': 'Anita Deshmukh', 'due': dOff(5), 'notes': 'Forecast accuracy 93%', 'status': 'Open'},
      {'section': 'Agenda', 'topic': 'Capacity gap on Assembly Line next month', 'owner': 'Vikram Shah', 'due': dOff(5), 'notes': '108% load', 'status': 'Open'},
      {'section': 'Decision', 'topic': 'Adopt scenario: Saturday overtime on Assembly Line', 'owner': 'Anita Deshmukh', 'due': dOff(5), 'notes': 'Pending approval', 'status': 'Open'},
      {'section': 'Action', 'topic': 'Confirm Volt Motors delivery of 20 motors', 'owner': 'Meera Nair', 'due': dOff(2), 'notes': '', 'status': 'In Progress'},
      {'section': 'Attendee', 'topic': 'Finance: budget review', 'owner': 'Sanjay Patil', 'due': dOff(5), 'notes': 'Optional', 'status': 'Open'},
    ]),

    // ── Integration ─────────────────────────────────────────────────
    'connections': _coded('CN-', [
      {'system': 'Make', 'baseUrl': '/api/mfg', 'authType': 'JWT (HS256, tenant claims)', 'keyStatus': 'Active', 'tenant': 'impacgo', 'lastSuccess': 'Today 09:12', 'rateLimit': 'n/a', 'status': 'Connected'},
      {'system': 'Chain', 'baseUrl': '/data', 'authType': 'JWT (role, jti, sid)', 'keyStatus': 'Active', 'tenant': 'impacgo', 'lastSuccess': 'Today 08:40', 'rateLimit': 'n/a', 'status': 'Connected'},
      {'system': 'Retail', 'baseUrl': '/api/v1/gateway', 'authType': 'X-API-Key (rk_…) + X-Tenant', 'keyStatus': 'Expiring', 'tenant': 'impacgo', 'lastSuccess': 'Today 08:05', 'rateLimit': '300 req/min', 'status': 'Connected'},
      {'system': 'HRMS', 'baseUrl': '/api/shifts', 'authType': 'JWT (shared with Make)', 'keyStatus': 'Active', 'tenant': 'impacgo', 'lastSuccess': 'Yesterday 22:10', 'rateLimit': 'n/a', 'status': 'Failed'},
      {'system': 'Finance', 'baseUrl': '/api/fin', 'authType': 'JWT, read only', 'keyStatus': 'Missing', 'tenant': 'impacgo', 'lastSuccess': '—', 'rateLimit': 'n/a', 'status': 'Not tested'},
    ]),
    'syncJobs': _coded('SJ-', [
      {'job': 'Items and BOMs from Make', 'schedule': 'Every 30 min', 'lastRun': 'Today 09:00', 'records': 14, 'cursor': 'updated_at > yesterday', 'nextRun': 'Today 09:30', 'status': 'Success'},
      {'job': 'Stock from Chain', 'schedule': 'Every 15 min', 'lastRun': 'Today 09:15', 'records': 38, 'cursor': 'full read', 'nextRun': 'Today 09:30', 'status': 'Running'},
      {'job': 'Retail stock movements', 'schedule': 'Hourly', 'lastRun': 'Today 09:00', 'records': 212, 'cursor': 'since last occurred_at', 'nextRun': 'Today 10:00', 'status': 'Success'},
      {'job': 'Shifts and attendance from HRMS', 'schedule': 'Hourly', 'lastRun': 'Yesterday 22:10', 'records': 0, 'cursor': 'full read', 'nextRun': 'Today 10:00', 'status': 'Failed'},
      {'job': 'Budgets from Finance', 'schedule': 'Daily 22:00', 'lastRun': '—', 'records': 0, 'cursor': '—', 'nextRun': 'Tonight 22:00', 'status': 'Paused'},
    ]),

    // ── Reports ─────────────────────────────────────────────────────
    'savedReports': _coded('SR-', [
      {'name': 'Weekly planning pack', 'report': 'Forecast accuracy', 'schedule': 'Weekly', 'format': 'PDF', 'recipients': 'Planners', 'status': 'Active'},
      {'name': 'Capacity watch', 'report': 'Work-centre utilisation', 'schedule': 'Daily', 'format': 'CSV', 'recipients': 'Vikram Shah', 'status': 'Active'},
      {'name': 'Supplier delivery review', 'report': 'Vendor on-time delivery', 'schedule': 'Monthly', 'format': 'PDF', 'recipients': 'Meera Nair', 'status': 'Draft'},
    ]),

    // ── Administration ──────────────────────────────────────────────
    'notifRules': _coded('NR-', [
      {'trigger': 'Material shortage raised', 'channel': 'In-app + Email', 'recipients': 'Planners', 'threshold': 'Any open shortage', 'status': 'Active'},
      {'trigger': 'Work centre overloaded', 'channel': 'In-app', 'recipients': 'Vikram Shah', 'threshold': 'Load above 90%', 'status': 'Active'},
      {'trigger': 'Approval waiting', 'channel': 'In-app + Email', 'recipients': 'Approvers', 'threshold': 'Older than 24 hours', 'status': 'Active'},
      {'trigger': 'Integration dead letter', 'channel': 'Email', 'recipients': 'Rohan Iyer', 'threshold': 'Any dead-letter event', 'status': 'Draft'},
    ]),

    // ── Planning Workbench ─────────────────────────────────────────
    'pegging': _coded('PG-', [
      _i('RM-1003', {'kind': 'Demand', 'sourceType': 'Parent BOM', 'sourceDoc': 'FG-4002 build (26)', 'qty': 26, 'date': dOff(5), 'status': 'Short'}),
      _i('RM-1003', {'kind': 'Demand', 'sourceType': 'Parent BOM', 'sourceDoc': 'FG-4001 build (55)', 'qty': 26, 'date': dOff(9), 'status': 'Short'}),
      _i('RM-1003', {'kind': 'Supply', 'sourceType': 'Purchase Order', 'sourceDoc': 'PO-4505', 'qty': 20, 'date': dOff(9), 'status': 'Open'}),
      _i('RM-1003', {'kind': 'Supply', 'sourceType': 'Plan', 'sourceDoc': 'PS-002 (suggested)', 'qty': 20, 'date': dOff(3), 'status': 'Open'}),
      _i('FG-4001', {'kind': 'Demand', 'sourceType': 'Sales Order', 'sourceDoc': 'SO-20418', 'qty': 18, 'date': dOff(9), 'status': 'Covered'}),
      _i('FG-4001', {'kind': 'Demand', 'sourceType': 'Forecast', 'sourceDoc': 'FC-001', 'qty': 27, 'date': dOff(20), 'status': 'Covered'}),
      _i('FG-4001', {'kind': 'Supply', 'sourceType': 'Work Order', 'sourceDoc': 'WO-8841', 'qty': 10, 'date': dOff(3), 'status': 'Covered'}),
    ]),
    'whereUsed': _coded('WU-', [
      {'parent': 'FG-4001', 'level': 1, 'component': 'SA-2001 Impeller Assembly', 'qtyPer': 1, 'scrap': 0, 'required': 55, 'available': 18},
      {'parent': 'FG-4001', 'level': 1, 'component': 'SA-2002 Motor Housing', 'qtyPer': 1, 'scrap': 0, 'required': 55, 'available': 12},
      {'parent': 'FG-4001', 'level': 1, 'component': 'SA-2003 Fastener & Bearing Kit', 'qtyPer': 1, 'scrap': 0, 'required': 55, 'available': 60},
      {'parent': 'FG-4001', 'level': 1, 'component': 'RM-1003 Motor 2 HP 3-phase', 'qtyPer': 1, 'scrap': 0, 'required': 55, 'available': 34},
      {'parent': 'FG-4001', 'level': 1, 'component': 'RM-1006 Powder Coat Paint', 'qtyPer': 0.8, 'scrap': 0, 'required': 44, 'available': 60},
      {'parent': 'SA-2001', 'level': 2, 'component': 'RM-1002 Aluminium Impeller Casting', 'qtyPer': 1, 'scrap': 2, 'required': 56, 'available': 70},
      {'parent': 'SA-2001', 'level': 2, 'component': 'RM-1004 Bearing 6205-2RS', 'qtyPer': 2, 'scrap': 0, 'required': 110, 'available': 420},
      {'parent': 'SA-2002', 'level': 2, 'component': 'RM-1001 MS Sheet 2 mm', 'qtyPer': 6, 'scrap': 5, 'required': 347, 'available': 2000},
      {'parent': 'FG-4002', 'level': 1, 'component': 'RM-1003 Motor 2 HP 3-phase', 'qtyPer': 1, 'scrap': 0, 'required': 33, 'available': 34},
      {'parent': 'FG-4002', 'level': 1, 'component': 'RM-1004 Bearing 6205-2RS', 'qtyPer': 2, 'scrap': 0, 'required': 66, 'available': 420},
      {'parent': 'FG-4003', 'level': 1, 'component': 'RM-1012 Panel Enclosure IP55', 'qtyPer': 1, 'scrap': 0, 'required': 53, 'available': 12},
      {'parent': 'FG-4003', 'level': 1, 'component': 'RM-1010 Copper Wire 2.5 sq mm', 'qtyPer': 1.5, 'scrap': 3, 'required': 82, 'available': 25},
    ]),

    // ── Release & Execution Tracker ────────────────────────────────
    'prodPlans': _coded('PP-', [
      {'planNo': 'MPLAN-0031', 'mpsSource': 'MPS-001', 'items': 'FG-4001', 'qty': 55, 'makeStatus': 'Released', 'woCreated': 3, 'releasedBy': 'Anita Deshmukh', 'releasedAt': dOff(-5), 'error': ''},
      {'planNo': 'MPLAN-0032', 'mpsSource': 'MPS-002', 'items': 'FG-4002', 'qty': 33, 'makeStatus': 'Approved', 'woCreated': 0, 'releasedBy': '', 'releasedAt': '', 'error': ''},
      {'planNo': 'MPLAN-0033', 'mpsSource': 'MPS-003', 'items': 'FG-4003', 'qty': 53, 'makeStatus': 'Released', 'woCreated': 4, 'releasedBy': 'Vikram Shah', 'releasedAt': dOff(-2), 'error': ''},
      {'planNo': 'MPLAN-0034', 'mpsSource': 'MPS-004', 'items': 'FG-4002', 'qty': 28, 'makeStatus': 'Submitted', 'woCreated': 0, 'releasedBy': '', 'releasedAt': '', 'error': ''},
      {'planNo': 'MPLAN-0035', 'mpsSource': 'MPS-005', 'items': 'FG-4001', 'qty': 48, 'makeStatus': 'Failed', 'woCreated': 0, 'releasedBy': '', 'releasedAt': '', 'error': 'Make rejected the plan: no active BOM for a component line'},
    ]),
    'workOrders': _coded('WO-', [
      _i('FG-4003', {'wo': 'WO-8844', 'qtyPlanned': 38, 'qtyDone': 20, 'scrap': 1, 'start': dOff(-4), 'due': dOff(10), 'workCenter': 'Assembly Line', 'status': 'In Progress'}),
      _i('FG-4002', {'wo': 'WO-8840', 'qtyPlanned': 8, 'qtyDone': 5, 'scrap': 0, 'start': dOff(-1), 'due': dOff(2), 'workCenter': 'Assembly Line', 'status': 'In Progress'}),
      _i('FG-4001', {'wo': 'WO-8841', 'qtyPlanned': 20, 'qtyDone': 0, 'scrap': 0, 'start': dOff(0), 'due': dOff(3), 'workCenter': 'Paint Shop', 'status': 'Released'}),
      _i('SA-2001', {'wo': 'WO-8838', 'qtyPlanned': 30, 'qtyDone': 30, 'scrap': 2, 'start': dOff(-9), 'due': dOff(-3), 'workCenter': 'CNC Machining', 'status': 'Completed'}),
      _i('SA-2002', {'wo': 'WO-8843', 'qtyPlanned': 45, 'qtyDone': 12, 'scrap': 0, 'start': dOff(-8), 'due': dOff(-2), 'workCenter': 'Welding Bay', 'status': 'Delayed'}),
    ]),
    'prDocs': _coded('PD-', [
      _i('RM-1012', {'docType': 'PR', 'docNo': 'PR-0411', 'qty': 30, 'vendor': 'Bharat Steel Traders', 'approval': 'Approved', 'promised': dOff(7), 'received': 0}),
      _i('RM-1012', {'docType': 'PO', 'docNo': 'PO-4502', 'qty': 30, 'vendor': 'Bharat Steel Traders', 'approval': 'Approved', 'promised': dOff(4), 'received': 0}),
      _i('RM-1003', {'docType': 'PO', 'docNo': 'PO-4505', 'qty': 20, 'vendor': 'Volt Motors & Drives', 'approval': 'Approved', 'promised': dOff(3), 'received': 0}),
      _i('RM-1004', {'docType': 'PO', 'docNo': 'PO-4504', 'qty': 200, 'vendor': 'Fastline Fasteners', 'approval': 'Approved', 'promised': dOff(-1), 'received': 100}),
      _i('RM-1010', {'docType': 'PR', 'docNo': 'PR-0415', 'qty': 70, 'vendor': 'Volt Motors & Drives', 'approval': 'Pending', 'promised': dOff(5), 'received': 0}),
    ]),
    'transfers': _coded('TRF-', [
      _i('FG-4003', {'trNo': 'TR-0217', 'qty': 12, 'from': fg, 'to': del, 'status': 'Dispatched'}),
      _i('FG-4002', {'trNo': 'TR-0218', 'qty': 8, 'from': fg, 'to': hyd, 'status': 'Approved'}),
      _i('FG-4001', {'trNo': 'TR-0219', 'qty': 20, 'from': fg, 'to': mum, 'status': 'Requested'}),
      _i('FG-4001', {'trNo': 'TR-0214', 'qty': 10, 'from': fg, 'to': mum, 'status': 'Received'}),
    ]),
    'releaseQueue': _coded('RQ-', [
      _i('FG-4002', {'docType': 'Production Plan', 'plannedDate': dOff(1), 'approver': 'Vikram Shah', 'blocker': '', 'status': 'Ready'}),
      _i('RM-1003', {'docType': 'Purchase Requisition', 'plannedDate': dOff(0), 'approver': 'Meera Nair', 'blocker': '', 'status': 'Ready'}),
      _i('FG-4001', {'docType': 'Transfer', 'plannedDate': dOff(3), 'approver': 'Rohan Iyer', 'blocker': 'Transfer not approved', 'status': 'Blocked'}),
      _i('FG-4001', {'docType': 'Production Plan', 'plannedDate': dOff(2), 'approver': 'Vikram Shah', 'blocker': 'Active BOM version missing for a component', 'status': 'Blocked'}),
      _i('RM-1012', {'docType': 'PO Expedite', 'plannedDate': dOff(0), 'approver': 'Meera Nair', 'blocker': '', 'status': 'Released'}),
    ]),

    // ── Master Data Readiness ──────────────────────────────────────
    'itemChecks': _coded('RI-', [
      _i('FG-4001', {'activeBom': 'Yes', 'bomStatus': 'Active', 'routing': 'RT-FG-4001', 'leadTime': 'Yes', 'supplier': 'n/a (made)', 'uom': 'Yes', 'safety': 'Yes', 'blockers': '', 'status': 'Ready'}),
      _i('FG-4002', {'activeBom': 'Yes', 'bomStatus': 'Draft', 'routing': 'RT-FG-4002', 'leadTime': 'Yes', 'supplier': 'n/a (made)', 'uom': 'Yes', 'safety': 'Yes', 'blockers': 'A second BOM version (v2) is still a draft; planning uses v1', 'status': 'Ready'}),
      _i('FG-4003', {'activeBom': 'Yes', 'bomStatus': 'Active', 'routing': 'RT-FG-4003', 'leadTime': 'Yes', 'supplier': 'n/a (made)', 'uom': 'Yes', 'safety': 'No', 'blockers': 'No safety-stock policy', 'status': 'Blocked'}),
      _i('SA-2003', {'activeBom': 'Yes', 'bomStatus': 'Active', 'routing': '—', 'leadTime': 'No', 'supplier': 'n/a (phantom)', 'uom': 'Yes', 'safety': 'No', 'blockers': 'Phantom BOM: no routing or lead time needed', 'status': 'Ready'}),
      _i('RM-1003', {'activeBom': 'n/a', 'bomStatus': 'n/a', 'routing': '—', 'leadTime': 'Yes', 'supplier': 'Volt Motors & Drives', 'uom': 'Yes', 'safety': 'Yes', 'blockers': '', 'status': 'Ready'}),
      _i('RM-1012', {'activeBom': 'n/a', 'bomStatus': 'n/a', 'routing': '—', 'leadTime': 'Yes', 'supplier': '', 'uom': 'Yes', 'safety': 'Yes', 'blockers': 'No preferred supplier set', 'status': 'Blocked'}),
    ]),
    'wcChecks': _coded('RW-', [
      {'workCenter': 'CNC Machining', 'machines': 2, 'shiftCalendar': 'Yes', 'capacitySet': 'Yes', 'costRate': 'Yes', 'blockers': '', 'status': 'Ready'},
      {'workCenter': 'Welding Bay', 'machines': 2, 'shiftCalendar': 'Yes', 'capacitySet': 'Yes', 'costRate': 'Yes', 'blockers': '', 'status': 'Ready'},
      {'workCenter': 'Paint Shop', 'machines': 1, 'shiftCalendar': 'Yes', 'capacitySet': 'Yes', 'costRate': 'Yes', 'blockers': '', 'status': 'Ready'},
      {'workCenter': 'Assembly Line', 'machines': 1, 'shiftCalendar': 'Yes', 'capacitySet': 'Yes', 'costRate': 'Yes', 'blockers': '', 'status': 'Ready'},
      {'workCenter': 'Testing & QC', 'machines': 1, 'shiftCalendar': 'Yes', 'capacitySet': 'Yes', 'costRate': 'Yes', 'blockers': '', 'status': 'Ready'},
      {'workCenter': 'Sheet Metal', 'machines': 1, 'shiftCalendar': 'No', 'capacitySet': 'Yes', 'costRate': 'No', 'blockers': 'No shift calendar and no cost rate', 'status': 'Blocked'},
    ]),
    'supplierChecks': _coded('RS-', [
      {'supplier': 'Bharat Steel Traders', 'leadTime': 'Yes', 'rate': 'Yes', 'active': 'Yes', 'approved': 'Yes', 'blockers': '', 'status': 'Ready'},
      {'supplier': 'Precision Castings Co.', 'leadTime': 'Yes', 'rate': 'Yes', 'active': 'Yes', 'approved': 'Yes', 'blockers': '', 'status': 'Ready'},
      {'supplier': 'Volt Motors & Drives', 'leadTime': 'Yes', 'rate': 'Yes', 'active': 'Yes', 'approved': 'Yes', 'blockers': '', 'status': 'Ready'},
      {'supplier': 'Fastline Fasteners', 'leadTime': 'Yes', 'rate': 'Yes', 'active': 'Yes', 'approved': 'Yes', 'blockers': '', 'status': 'Ready'},
      {'supplier': 'Shakti Galvanizers', 'leadTime': 'No', 'rate': 'No', 'active': 'Yes', 'approved': 'Yes', 'blockers': 'Job worker: lead time and rate set per job, not on the supplier', 'status': 'Ready'},
    ]),
    'syncStatus': _coded('RY-', [
      {'entity': 'Items', 'source': 'Make /api/mfg/items', 'lastRead': 'Today 09:00', 'records': 14, 'mismatches': 0, 'note': '', 'status': 'In Sync'},
      {'entity': 'BOMs and routings', 'source': 'Make /api/mfg/boms', 'lastRead': 'Today 09:00', 'records': 7, 'mismatches': 1, 'note': 'FG-4002 has a draft v2 that Plan ignores', 'status': 'Review'},
      {'entity': 'Stock on hand', 'source': 'Chain scm_bins vs Make scm_stock_balances', 'lastRead': 'Today 09:15', 'records': 38, 'mismatches': 4, 'note': 'The two modules keep stock in different tables, so on-hand can differ by a few units', 'status': 'Review'},
      {'entity': 'Retail stock and sales', 'source': 'Retail gateway', 'lastRead': 'Today 09:00', 'records': 212, 'mismatches': 0, 'note': '', 'status': 'In Sync'},
      {'entity': 'Shifts and attendance', 'source': 'HRMS /api/shifts', 'lastRead': 'Yesterday 22:10', 'records': 0, 'mismatches': 0, 'note': 'Last read failed', 'status': 'Failed'},
    ]),

    // ── Supplier Planning ──────────────────────────────────────────
    'scorecard': _coded('SS-', [
      {'vendor': 'Bharat Steel Traders', 'otd': 96, 'leadVar': 0.4, 'rejectPct': 1, 'priceVar': 0.8, 'rating': 4.6},
      {'vendor': 'Precision Castings Co.', 'otd': 88, 'leadVar': 1.8, 'rejectPct': 3, 'priceVar': 1.5, 'rating': 4.0},
      {'vendor': 'Volt Motors & Drives', 'otd': 78, 'leadVar': 4.5, 'rejectPct': 2, 'priceVar': 2.2, 'rating': 3.6},
      {'vendor': 'Fastline Fasteners', 'otd': 94, 'leadVar': 0.2, 'rejectPct': 1, 'priceVar': -0.5, 'rating': 4.5},
    ]),
    'commitments': _coded('SM-', [
      {'vendor': 'Bharat Steel Traders', 'plannedSpend': 185000, 'orders': 6, 'limit': 8, 'status': 'Within Limit'},
      {'vendor': 'Precision Castings Co.', 'plannedSpend': 96000, 'orders': 5, 'limit': 6, 'status': 'Near Limit'},
      {'vendor': 'Volt Motors & Drives', 'plannedSpend': 274000, 'orders': 6, 'limit': 5, 'status': 'Over Limit'},
      {'vendor': 'Fastline Fasteners', 'plannedSpend': 41000, 'orders': 4, 'limit': 10, 'status': 'Within Limit'},
    ]),
    'quotes': _coded('SQ-', [
      _i('RM-1003', {'rfq': 'RFQ-0107', 'vendor': 'Volt Motors & Drives', 'rate': 6850, 'moq': 5, 'validTill': dOff(20), 'status': 'Accepted'}),
      _i('RM-1003', {'rfq': 'RFQ-0107', 'vendor': 'Precision Castings Co.', 'rate': 7120, 'moq': 10, 'validTill': dOff(20), 'status': 'Open'}),
      _i('RM-1001', {'rfq': 'RFQ-0108', 'vendor': 'Bharat Steel Traders', 'rate': 78, 'moq': 500, 'validTill': dOff(12), 'status': 'Accepted'}),
      _i('RM-1004', {'rfq': 'RFQ-0099', 'vendor': 'Fastline Fasteners', 'rate': 140, 'moq': 100, 'validTill': dOff(-10), 'status': 'Expired'}),
    ]),
    'supplierTrend': _coded('PT-', [
      for (final v in ['Bharat Steel Traders', 'Volt Motors & Drives'])
        for (final x in [
          [3, 5], [2, 4], [1, 5]
        ])
          {
            'vendor': v,
            'month': monthLabel(-x[0]),
            'otd': v.startsWith('Bharat') ? 92 + x[1] : 70 + x[1] * 2,
            'leadActual': v.startsWith('Bharat') ? 5 : 14 + x[0],
            'orders': 4 + x[1],
          }
    ]),

    // ── Job-work ───────────────────────────────────────────────────
    'jobOps': _coded('JO-', [
      _i('SA-2002', {'operation': 'Galvanizing', 'worker': 'Shakti Galvanizers', 'sent': 45, 'returned': 0, 'due': dOff(4), 'rate': 95, 'status': 'Sent'}),
      _i('FG-4001', {'operation': 'Powder coating', 'worker': 'Coatwell Powder Coaters', 'sent': 20, 'returned': 10, 'due': dOff(2), 'rate': 140, 'status': 'Partially Received'}),
      _i('FG-4003', {'operation': 'Powder coating', 'worker': 'Coatwell Powder Coaters', 'sent': 38, 'returned': 38, 'due': dOff(-3), 'rate': 140, 'status': 'Received'}),
      _i('SA-2002', {'operation': 'Galvanizing', 'worker': 'Shakti Galvanizers', 'sent': 0, 'returned': 0, 'due': dOff(9), 'rate': 95, 'status': 'Planned'}),
    ]),
    'jobMaterial': _coded('JM-', [
      _i('SA-2002', {'worker': 'Shakti Galvanizers', 'qty': 45, 'since': dOff(-3), 'status': 'On Track'}),
      _i('FG-4001', {'worker': 'Coatwell Powder Coaters', 'qty': 10, 'since': dOff(-9), 'status': 'Delayed'}),
    ]),
    'jobCapacity': _coded('JC-', [
      {'worker': 'Shakti Galvanizers', 'weeklyCapacity': 120, 'load': 45, 'status': 'Available'},
      {'worker': 'Coatwell Powder Coaters', 'weeklyCapacity': 60, 'load': 52, 'status': 'Near Capacity'},
    ]),

    // ── Distribution Network ───────────────────────────────────────
    'stores': _coded('DS-', [
      {'store': mum, 'stock': 4, 'coverDays': 5, 'weeklySales': 6, 'source': 'Retail gateway /stock', 'status': 'Low Stock'},
      {'store': del, 'stock': 6, 'coverDays': 7, 'weeklySales': 6, 'source': 'Retail gateway /stock', 'status': 'Low Stock'},
      {'store': hyd, 'stock': 3, 'coverDays': 6, 'weeklySales': 3, 'source': 'Retail gateway /stock', 'status': 'Low Stock'},
    ]),
    'lanes': _coded('LN-', [
      {'from': fg, 'to': mum, 'transitDays': 2, 'cost': 120, 'status': 'Active'},
      {'from': fg, 'to': del, 'transitDays': 3, 'cost': 160, 'status': 'Active'},
      {'from': fg, 'to': hyd, 'transitDays': 2, 'cost': 140, 'status': 'Active'},
      {'from': mum, 'to': del, 'transitDays': 3, 'cost': 150, 'status': 'Draft'},
    ]),
    'transferPlan': _coded('TP-', [
      _i('FG-4001', {'from': fg, 'to': mum, 'qty': 20, 'date': dOff(6), 'status': 'Pending Approval'}),
      _i('FG-4003', {'from': fg, 'to': del, 'qty': 12, 'date': dOff(9), 'status': 'Approved'}),
      _i('FG-4002', {'from': fg, 'to': hyd, 'qty': 8, 'date': dOff(8), 'status': 'Dispatched'}),
      _i('FG-4003', {'from': fg, 'to': mum, 'qty': 6, 'date': dOff(12), 'status': 'Draft'}),
    ]),
    'sellThrough': _coded('SL-', [
      _i('FG-4001', {'store': mum, 'week': 'W-2', 'sold': 6, 'endStock': 10, 'sellPct': 38}),
      _i('FG-4001', {'store': mum, 'week': 'W-1', 'sold': 7, 'endStock': 4, 'sellPct': 64}),
      _i('FG-4003', {'store': del, 'week': 'W-2', 'sold': 5, 'endStock': 11, 'sellPct': 31}),
      _i('FG-4003', {'store': del, 'week': 'W-1', 'sold': 7, 'endStock': 6, 'sellPct': 54}),
      _i('FG-4002', {'store': hyd, 'week': 'W-1', 'sold': 3, 'endStock': 3, 'sellPct': 50}),
    ]),

    // ── Plan Versions ──────────────────────────────────────────────
    'versions': _coded('VR-', [
      {'name': 'v3 baseline', 'type': 'Baseline', 'createdBy': 'Anita Deshmukh', 'frozen': 'Yes', 'basis': 'Approved S&OP, last month', 'demand': 330, 'supply': 345, 'capacity': 82, 'cost': 5420000, 'status': 'Active'},
      {'name': 'v4 working plan', 'type': 'Scenario', 'createdBy': 'Anita Deshmukh', 'frozen': 'No', 'basis': 'v3 + demand revision', 'demand': 362, 'supply': 352, 'capacity': 91, 'cost': 5710000, 'status': 'Draft'},
      {'name': 'v4 overtime option', 'type': 'Scenario', 'createdBy': 'Vikram Shah', 'frozen': 'No', 'basis': 'v4 + Saturday shift', 'demand': 362, 'supply': 366, 'capacity': 84, 'cost': 5790000, 'status': 'Draft'},
      {'name': 'v2 baseline', 'type': 'Baseline', 'createdBy': 'Anita Deshmukh', 'frozen': 'Yes', 'basis': 'Approved S&OP, two months ago', 'demand': 305, 'supply': 312, 'capacity': 76, 'cost': 5180000, 'status': 'Archived'},
    ]),
    'rollbackLog': _coded('RB-', [
      {'version': 'v3 baseline', 'action': 'Frozen', 'by': 'Anita Deshmukh', 'time': 'Last month, 18:20', 'reason': 'S&OP sign-off'},
      {'version': 'v4 working plan', 'action': 'Created from v3', 'by': 'Anita Deshmukh', 'time': 'Last week, 11:05', 'reason': 'Demand revision after Q3 review'},
    ]),

    // ── Cost & Budget Outlook ──────────────────────────────────────
    'costOutlook': _coded('CO-', [
      {'period': monthLabel(0), 'costCentre': 'Pune Plant 2', 'material': 2640000, 'labour': 610000, 'overhead': 420000},
      {'period': monthLabel(0), 'costCentre': 'Bengaluru Plant 1', 'material': 1180000, 'labour': 340000, 'overhead': 260000},
      {'period': monthLabel(1), 'costCentre': 'Pune Plant 2', 'material': 2810000, 'labour': 640000, 'overhead': 430000},
      {'period': monthLabel(1), 'costCentre': 'Bengaluru Plant 1', 'material': 1240000, 'labour': 350000, 'overhead': 265000},
    ]),
    'budgetVsPlan': _coded('BV-', [
      {'line': 'Raw material purchases', 'budget': 4000000, 'plan': 3820000, 'status': 'On Target'},
      {'line': 'Direct labour', 'budget': 950000, 'plan': 950000, 'status': 'On Target'},
      {'line': 'Manufacturing overhead', 'budget': 680000, 'plan': 680000, 'status': 'On Target'},
      {'line': 'Overtime', 'budget': 60000, 'plan': 96000, 'status': 'Critical'},
      {'line': 'Job work charges', 'budget': 90000, 'plan': 98000, 'status': 'Review'},
    ]),
    'ledgerLines': _coded('LD-', [
      {'date': dOff(-6), 'account': 'Raw material consumed', 'costCentre': 'Pune Plant 2', 'description': 'WO-8838 material issue', 'debit': 184000, 'credit': 0},
      {'date': dOff(-6), 'account': 'Work in progress', 'costCentre': 'Pune Plant 2', 'description': 'WO-8838 labour and overhead', 'debit': 62000, 'credit': 0},
      {'date': dOff(-3), 'account': 'Goods received not billed', 'costCentre': 'Bengaluru Plant 1', 'description': 'GRN-3391 Panel enclosures', 'debit': 0, 'credit': 63000},
    ]),

    // ── Notifications & Tasks ──────────────────────────────────────
    'tasks': _coded('TK-', [
      {'task': 'Approve purchase suggestion for Motor 2 HP', 'source': 'MRP', 'due': dOff(1), 'priority': 'High', 'owner': 'Anita Deshmukh', 'link': 'PS-002', 'status': 'Open'},
      {'task': 'Resolve Assembly Line overload next month', 'source': 'Capacity', 'due': dOff(3), 'priority': 'High', 'owner': 'Vikram Shah', 'link': 'RC-004', 'status': 'In Progress'},
      {'task': 'Retry failed purchase requisition PS-004', 'source': 'Integration Hub', 'due': dOff(1), 'priority': 'Medium', 'owner': 'Rohan Iyer', 'link': 'EVT-19988', 'status': 'Open'},
      {'task': 'Add a safety-stock policy for FG-4003', 'source': 'Master Data Readiness', 'due': dOff(6), 'priority': 'Low', 'owner': 'Meera Nair', 'link': 'RI-003', 'status': 'Open'},
    ]),
    'alertRows': _coded('AR-', [
      {'rule': 'Material shortage raised', 'message': 'Motor 2 HP 3-phase is short by 18 units for ${dOff(3)}', 'time': 'Today 08:42', 'severity': 'Critical', 'status': 'Unread'},
      {'rule': 'Work centre overloaded', 'message': 'Assembly Line is at 96% this week', 'time': 'Today 08:10', 'severity': 'High', 'status': 'Unread'},
      {'rule': 'Integration dead letter', 'message': 'Workforce request RS-003 failed after 5 attempts', 'time': 'Yesterday 17:55', 'severity': 'High', 'status': 'Read'},
      {'rule': 'Approval waiting', 'message': '11 items are waiting for a decision', 'time': 'Yesterday 09:00', 'severity': 'Medium', 'status': 'Read'},
    ]),
    'mentions': _coded('MN-', [
      {'record': 'Forecast FC-004', 'by': 'Vikram Shah', 'comment': 'Can we move this to the higher confidence model before approval?', 'time': 'Today 09:05', 'status': 'Unread'},
      {'record': 'Scenario SC-002', 'by': 'Sanjay Patil', 'comment': 'Overtime cost needs to match the HR rate card.', 'time': 'Yesterday 15:30', 'status': 'Read'},
    ]),
  };
}
