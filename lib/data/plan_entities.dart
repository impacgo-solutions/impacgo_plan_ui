import 'package:flutter/material.dart';

import '../widgets/reset_password_dialog.dart';

import '../core/utils/formatters.dart';
import 'erp_map.dart';
import 'plan_core.dart';
import 'plan_ext_defs.dart';
import 'plan_store.dart';

// ── reference data shared by forms and seeds ────────────────────────────
const kCompanies = [
  'IMPACGO Manufacturing Pvt Ltd',
  'IMPACGO Precision Components Inc',
  'IMPACGO Auto Parts FZE',
];

const kPlants = [
  'Bengaluru Plant 1 (Machining)',
  'Pune Plant 2 (Assembly)',
  'Chennai Plant 3 (Sheet Metal)',
  'Austin Plant (US Assembly)',
];

/// One permission column per screen, in sidebar order (see `kNav`).
const kRbacCols = [
  'Workspace',
  'Demand Planning',
  'MRP',
  'Master Schedule',
  'Capacity Planning',
  'Inventory Planning',
  'Procurement Planning',
  'Scheduling',
  'Exceptions',
  'Approvals',
  'Release Tracker',
  'Integration Hub',
  'Planning Settings',
  'Administration',
];

class ItemDef {
  final String code, name, type, uom;
  final num rate;
  final int leadTime;
  const ItemDef(this.code, this.name, this.type, this.uom, this.rate, this.leadTime);
}

// Item master as held by Make / Chain (core_items). Codes, names, units and
// rates are those of the Make demo master; lead time is the purchase lead for
// bought items and the manufacturing lead for made ones. Finished goods and
// sub-assemblies carry no standard rate (Make costs them from the BOM).
const kItems = [
  ItemDef('RM-1001', 'MS Sheet 2 mm', 'Raw Material', 'KG', 78, 7),
  ItemDef('RM-1002', 'Aluminium Impeller Casting', 'Raw Material', 'PCS', 640, 10),
  ItemDef('RM-1003', 'Motor 2 HP 3-phase', 'Raw Material', 'PCS', 6850, 14),
  ItemDef('RM-1004', 'Bearing 6205-2RS', 'Raw Material', 'PCS', 145, 7),
  ItemDef('RM-1005', 'M8 Hex Bolt Set (zinc)', 'Raw Material', 'SET', 22, 7),
  ItemDef('RM-1006', 'Powder Coat Paint RAL 5015', 'Raw Material', 'KG', 410, 7),
  ItemDef('RM-1010', 'Copper Wire 2.5 sq mm', 'Raw Material', 'KG', 890, 7),
  ItemDef('RM-1012', 'Panel Enclosure IP55', 'Raw Material', 'PCS', 2100, 7),
  ItemDef('SA-2001', 'Impeller Assembly', 'Sub-Assembly', 'PCS', 0, 2),
  ItemDef('SA-2002', 'Motor Housing (fabricated)', 'Sub-Assembly', 'PCS', 0, 2),
  ItemDef('SA-2003', 'Fastener & Bearing Kit', 'Sub-Assembly', 'SET', 0, 0),
  ItemDef('FG-4001', 'Industrial Blower IB-200', 'Finished Good', 'PCS', 0, 4),
  ItemDef('FG-4002', 'Centrifugal Pump PA-50', 'Finished Good', 'PCS', 0, 3),
  ItemDef('FG-4003', 'Motor Control Panel CP-10', 'Finished Good', 'PCS', 0, 3),
];

ItemDef? itemOf(String? code) {
  for (final i in kItems) {
    if (i.code == code) return i;
  }
  return null;
}

String itemName(String? code) => itemOf(code)?.name ?? '$code';
String itemLabel(String code) => '$code · ${itemName(code)}';

List<String> itemCodes([String? type]) =>
    [for (final i in kItems) if (type == null || i.type == type) i.code];

// Suppliers (core_suppliers): SUP-01..04 and the two job workers.
const kVendors = [
  'Bharat Steel Traders',
  'Precision Castings Co.',
  'Volt Motors & Drives',
  'Fastline Fasteners',
  'Shakti Galvanizers',
  'Coatwell Powder Coaters',
];

// Work centres WC-01..WC-06 (mfg_work_centers).
const kWorkCenters = [
  'CNC Machining',
  'Welding Bay',
  'Paint Shop',
  'Assembly Line',
  'Testing & QC',
  'Sheet Metal',
];

// Shifts SH-A and SH-B (hcm_shifts), kept by HRMS.
const kShifts = [
  'General Shift (09:00–17:30)',
  'Second Shift (17:30–02:00)',
];

// Warehouses WH-FG / WH-STR / WH-STR2 (core_warehouses) and the retail stores
// the Retail gateway lists (GET /api/v1/gateway/stores).
const kLocations = [
  'Finished Goods (WH-FG)',
  'Main Stores (WH-STR)',
  'Bonded Stores (WH-STR2)',
  'Mumbai Retail Store',
  'Delhi Retail Store',
  'Hyderabad Retail Store',
];

const kOwners = ['Anita Deshmukh', 'Vikram Shah', 'Rohan Iyer', 'Meera Nair', 'Sanjay Patil'];

const kBuiltInRoles = [
  'Supply Chain Manager',
  'Demand Planner',
  'Materials Planner',
  'Production Scheduler',
  'Procurement Analyst',
  'Plant Manager (Read-only)',
];

/// The roles a user can be given: built-in ones plus custom roles added under
/// Administration. Reset when a store is created.
final kRoles = [...kBuiltInRoles];

// ── helpers ──────────────────────────────────────────────────────────────
void _setUserStatus(ActionContext c, Rec r, String status) {
  _s(c).update('users', '${r['code']}', {'status': status}, note: status == 'Active' ? 'Account switched on' : 'Account switched off');
  c.toast('${r['name']} ${status == 'Active' ? 'switched on' : 'switched off'}.');
}

/// The demo has no sign-in service: the new password is checked and the reset
/// is recorded in the audit log, but the password itself is not stored.
Future<void> _resetPassword(ActionContext c, Rec r) async {
  final ok = await showDialog<bool>(context: c.context, builder: (_) => ResetPasswordDialog(name: '${r['name']}'));
  if (ok != true) return;
  _s(c).audit('Reset password', '${r['name']}', 'Administration');
  _s(c).touch();
  c.toast('Password reset for ${r['name']}.');
}

PlanStore _s(ActionContext c) => c.store as PlanStore;

String capacityStatus(double util) => util >= PlanSettings.overloadPct
    ? 'Overloaded'
    : util >= PlanSettings.nearCapacityPct
        ? 'Near Capacity'
        : 'Available';

void _deriveItem(Rec r) {
  final code = r['item'] as String?;
  if (code != null) r['name'] = itemName(code);
}

bool _is(Rec r, String s) => r['status'] == s;

ActionDef _approve(String entity, {String event = '', String target = 'Make', String? api, String to = 'Approved', String label = 'Approve'}) =>
    ActionDef(
      label: label,
      icon: Icons.check,
      primary: true,
      approval: true,
      visible: (r) => _is(r, 'Pending Approval'),
      run: (c, r) async {
        final def = entityDefs[entity]!;
        _s(c).setStatus(entity, '${r[def.codeKey]}', to,
            note: '$label by ${_s(c).userName}', event: event.isEmpty ? null : event, target: target, api: api);
        c.toast(event.isEmpty
            ? '${def.titleOf(r)} approved.'
            : '${def.titleOf(r)} approved. $event published to $target.');
      },
    );

ActionDef _reject(String entity) => ActionDef(
      label: 'Reject',
      icon: Icons.close,
      danger: true,
      approval: true,
      confirm: 'The request returns to the planner as Rejected.',
      visible: (r) => _is(r, 'Pending Approval'),
      run: (c, r) async {
        final def = entityDefs[entity]!;
        _s(c).setStatus(entity, '${r[def.codeKey]}', 'Rejected', note: 'Rejected by ${_s(c).userName}');
        c.toast('${def.titleOf(r)} rejected.');
      },
    );

ActionDef _submit(String entity) => ActionDef(
      label: 'Submit for Approval',
      icon: Icons.send_outlined,
      visible: (r) => _is(r, 'Draft') || _is(r, 'Rejected'),
      run: (c, r) async {
        final def = entityDefs[entity]!;
        _s(c).setStatus(entity, '${r[def.codeKey]}', 'Pending Approval', note: 'Submitted for approval');
        c.toast('${def.titleOf(r)} submitted for approval.');
      },
    );


// ── entity definitions ───────────────────────────────────────────────────
final Map<String, EntityDef> entityDefs = withExtensions({
  // ───────────────────────── Demand ─────────────────────────
  'signals': EntityDef(
    id: 'signals',
    singular: 'Demand Signal',
    plural: 'Demand Signals',
    module: 'Demand Planning',
    prefix: 'DS-',
    filters: ['source', 'status'],
    emptyMessage: 'No demand signals match your search or filters.',
    beforeSave: _deriveItem,
    defaults: () => {'source': 'Sales Order', 'priority': 'Medium', 'status': 'Confirmed', 'dueDate': dOff(14)},
    title: (r) => '${r['code']} — ${r['name']}',
    subtitle: (r) => '${r['source']} · ${r['reference'] ?? ''}',
    fields: [
      const FieldDef('code', 'Signal ID', inForm: false),
      const FieldDef('source', 'Source', type: FT.select, options: ['Sales Order', 'Retail POS', 'Chain Store', 'Distributor', 'Project', 'Manual'], required: true),
      const FieldDef('reference', 'Reference', hint: 'e.g. SO-20418', required: true),
      FieldDef('item', 'Item', type: FT.select, options: itemCodes('Finished Good'), required: true, inTable: false, optionLabel: itemLabel),
      const FieldDef('name', 'Item', inForm: false, strong: true, subKey: 'item'),
      const FieldDef('customer', 'Customer / Location', required: true),
      const FieldDef('qty', 'Quantity', type: FT.number, required: true, min: 1),
      const FieldDef('dueDate', 'Due Date', type: FT.date, required: true),
      const FieldDef('priority', 'Priority', type: FT.select, options: ['High', 'Medium', 'Low']),
      const FieldDef('status', 'Status', type: FT.badge, options: ['Confirmed', 'Forecast Only', 'Consumed', 'Cancelled']),
    ],
    actions: [
      ActionDef(
        label: 'Net Against Forecast',
        icon: Icons.merge_type,
        visible: (r) => _is(r, 'Forecast Only'),
        run: (c, r) async {
          _s(c).setStatus('signals', '${r['code']}', 'Confirmed', note: 'Netted against forecast');
          c.toast('${r['code']} netted against the forecast.');
        },
      ),
    ],
  ),
  'models': EntityDef(
    id: 'models',
    singular: 'Forecast Model',
    plural: 'Forecast Models',
    module: 'Demand Planning',
    prefix: 'FM-',
    filters: ['type', 'status'],
    emptyMessage: 'No forecast models found.',
    defaults: () => {'type': 'Statistical', 'status': 'Active', 'accuracy': 80},
    title: (r) => '${r['name']}',
    subtitle: (r) => '${r['type']} model · ${r['usedFor']}',
    fields: const [
      FieldDef('code', 'Model ID', inForm: false),
      FieldDef('name', 'Model', required: true, strong: true),
      FieldDef('type', 'Type', type: FT.select, options: ['Statistical', 'Judgmental', 'Machine Learning', 'Hybrid'], required: true),
      FieldDef('usedFor', 'Used For', required: true, hint: 'e.g. Fast-moving finished goods'),
      FieldDef('accuracy', 'Accuracy', type: FT.progress, min: 0, max: 100),
      FieldDef('status', 'Status', type: FT.badge, options: ['Active', 'Inactive']),
    ],
    actions: [
      ActionDef(
        label: 'Deactivate',
        icon: Icons.pause_circle_outline,
        visible: (r) => _is(r, 'Active'),
        run: (c, r) async {
          _s(c).setStatus('models', '${r['code']}', 'Inactive', note: 'Model deactivated');
          c.toast('${r['name']} deactivated.');
        },
      ),
      ActionDef(
        label: 'Activate',
        icon: Icons.play_circle_outline,
        visible: (r) => _is(r, 'Inactive'),
        run: (c, r) async {
          _s(c).setStatus('models', '${r['code']}', 'Active', note: 'Model activated');
          c.toast('${r['name']} activated.');
        },
      ),
    ],
  ),
  'forecasts': EntityDef(
    id: 'forecasts',
    singular: 'Sales Forecast',
    plural: 'Sales Forecasts',
    module: 'Demand Planning',
    prefix: 'FC-',
    filters: ['period', 'confidence', 'status'],
    approvalLabel: 'Sales Forecast',
    emptyMessage: 'No forecasts match your search or filters.',
    beforeSave: _deriveItem,
    defaults: () => {'period': monthLabel(1), 'confidence': 'Medium', 'status': 'Draft', 'model': 'Exponential Smoothing'},
    title: (r) => '${r['item']} · ${r['period']}',
    subtitle: (r) => '${r['name']}',
    fields: [
      const FieldDef('code', 'Forecast ID', inForm: false),
      FieldDef('item', 'Item', type: FT.select, options: itemCodes('Finished Good'), required: true, inTable: false, optionLabel: itemLabel),
      const FieldDef('name', 'Item', inForm: false, strong: true, subKey: 'item'),
      FieldDef('period', 'Period', type: FT.select, options: [monthLabel(0), monthLabel(1), monthLabel(2), monthLabel(3)], required: true),
      const FieldDef('model', 'Model', type: FT.select, options: ['Moving Average (3-Month)', 'Exponential Smoothing', 'Linear Regression — Trend', 'Seasonal Index Model', 'Sales Rep Manual Override'], inTable: false),
      const FieldDef('forecastQty', 'Forecast Qty', type: FT.number, required: true, min: 1),
      const FieldDef('actualLastMonth', 'Actual (Last Month)', type: FT.number),
      const FieldDef('confidence', 'Confidence', type: FT.select, options: ['High', 'Medium', 'Low']),
      const FieldDef('status', 'Status', type: FT.badge, options: ['Draft', 'Pending Approval', 'Approved', 'Rejected']),
    ],
    actions: [
      _submit('forecasts'),
      _approve('forecasts', event: 'ForecastApproved', target: 'Reporting', api: ErpApi.planInternal),
      _reject('forecasts'),
    ],
  ),
  'seasonal': EntityDef(
    id: 'seasonal',
    singular: 'Seasonal Profile',
    plural: 'Seasonal Profiles',
    module: 'Demand Planning',
    prefix: 'SP-',
    filters: ['status'],
    beforeSave: _deriveItem,
    defaults: () => {'status': 'Active', 'seasonalIndex': 1.1},
    title: (r) => '${r['item']} · ${r['season']}',
    subtitle: (r) => '${r['name']}',
    fields: [
      const FieldDef('code', 'Profile ID', inForm: false),
      FieldDef('item', 'Item', type: FT.select, options: itemCodes('Finished Good'), required: true, inTable: false, optionLabel: itemLabel),
      const FieldDef('name', 'Item', inForm: false, strong: true, subKey: 'item'),
      const FieldDef('season', 'Season', required: true, hint: 'e.g. Summer (Apr–Jun)'),
      const FieldDef('seasonalIndex', 'Seasonal Index', type: FT.decimal, required: true, min: 0.1, max: 5),
      const FieldDef('peakMonth', 'Peak Month'),
      const FieldDef('status', 'Status', type: FT.badge, options: ['Active', 'Inactive']),
    ],
  ),
  'accuracy': EntityDef(
    id: 'accuracy',
    singular: 'Accuracy Record',
    plural: 'Forecast Accuracy',
    module: 'Demand Planning',
    prefix: 'FA-',
    canAdd: false,
    canEdit: false,
    canDelete: false,
    filters: ['period', 'status'],
    title: (r) => '${r['item']} · ${r['period']}',
    subtitle: (r) => '${r['name']}',
    fields: [
      const FieldDef('code', 'Record ID', inForm: false),
      const FieldDef('name', 'Item', strong: true, subKey: 'item'),
      const FieldDef('period', 'Period'),
      const FieldDef('forecastQty', 'Forecast', type: FT.number),
      const FieldDef('actualQty', 'Actual', type: FT.number),
      FieldDef('bias', 'Bias', type: FT.number, compute: (r) => numOf(r['forecastQty']) - numOf(r['actualQty'])),
      FieldDef('accuracyPct', 'Accuracy', type: FT.progress, compute: _accuracyOf),
      FieldDef('status', 'Status', type: FT.badge, compute: (r) => _accuracyOf(r) >= PlanSettings.lowAccuracyPct ? 'On Target' : 'Review'),
    ],
  ),

  // ───────────────────────── Supply · MRP ─────────────────────────
  'mrpRuns': EntityDef(
    id: 'mrpRuns',
    singular: 'MRP Run',
    plural: 'MRP Runs',
    module: 'Material Requirement Planning',
    prefix: 'MRP-2026-',
    filters: ['status'],
    canAdd: false,
    canEdit: false,
    canDelete: false,
    emptyMessage: 'No MRP runs yet. Use Run MRP to plan materials for the horizon.',
    title: (r) => '${r['code']}',
    subtitle: (r) => 'Horizon ${r['horizon']}',
    fields: const [
      FieldDef('code', 'Run ID', strong: true, inForm: false),
      FieldDef('date', 'Run Date', type: FT.date),
      FieldDef('horizon', 'Planning Horizon'),
      FieldDef('mode', 'Mode'),
      FieldDef('itemsPlanned', 'Items Planned', type: FT.number),
      FieldDef('shortagesFound', 'Shortages Found', type: FT.number),
      FieldDef('runBy', 'Run By'),
      FieldDef('status', 'Status', type: FT.badge),
    ],
  ),
  'shortages': EntityDef(
    id: 'shortages',
    singular: 'Material Shortage',
    plural: 'Material Shortages',
    module: 'Material Requirement Planning',
    prefix: 'SH-',
    filters: ['status'],
    canAdd: false,
    emptyMessage: 'No material shortages. Every requirement is covered.',
    title: (r) => '${r['item']} — ${r['name']}',
    subtitle: (r) => 'Needed by ${fmtDate(r['neededBy'])}',
    fields: [
      const FieldDef('code', 'Shortage ID', inForm: false),
      const FieldDef('name', 'Item', strong: true, subKey: 'item', inForm: false),
      const FieldDef('required', 'Required', type: FT.number),
      const FieldDef('available', 'Available', type: FT.number),
      const FieldDef('onOrder', 'On Order', type: FT.number, inTable: false),
      FieldDef('shortfall', 'Shortfall', type: FT.number, compute: (r) => numOf(r['required']) - numOf(r['available'])),
      const FieldDef('neededBy', 'Needed By', type: FT.date),
      const FieldDef('mrpRun', 'MRP Run', inTable: false),
      const FieldDef('status', 'Status', type: FT.badge, options: ['Open', 'Purchase Raised', 'Resolved']),
    ],
    actions: [
      ActionDef(
        label: 'Raise Purchase Requisition',
        icon: Icons.shopping_cart_outlined,
        primary: true,
        visible: (r) => _is(r, 'Open'),
        run: (c, r) async {
          _s(c).setStatus('shortages', '${r['code']}', 'Purchase Raised',
              note: 'Purchase requisition raised', event: 'PurchaseRequisitionCreated', target: 'Chain', api: ErpApi.chainPurchaseRequest);
          c.toast('Purchase requisition for ${r['name']} sent to Chain (SCM).');
        },
      ),
      ActionDef(
        label: 'Mark Resolved',
        icon: Icons.check_circle_outline,
        visible: (r) => _is(r, 'Purchase Raised'),
        run: (c, r) async {
          _s(c).setStatus('shortages', '${r['code']}', 'Resolved', note: 'Shortage resolved — receipt confirmed');
          c.toast('${r['name']} shortage marked resolved.');
        },
      ),
    ],
  ),
  'suggPurchase': EntityDef(
    id: 'suggPurchase',
    singular: 'Purchase Suggestion',
    plural: 'Suggested Purchase Orders',
    module: 'Material Requirement Planning',
    prefix: 'PS-',
    filters: ['vendor', 'status'],
    approvalLabel: 'Purchase Suggestion',
    emptyMessage: 'No purchase suggestions match your search or filters.',
    beforeSave: _deriveItem,
    defaults: () => {'status': 'Pending Approval', 'requiredBy': dOff(14), 'vendor': kVendors[0]},
    title: (r) => '${r['item']} — ${r['qty']} units',
    subtitle: (r) => '${r['name']} · ${r['vendor']}',
    fields: [
      const FieldDef('code', 'Suggestion ID', inForm: false),
      FieldDef('item', 'Item', type: FT.select, options: itemCodes(), required: true, inTable: false, optionLabel: itemLabel),
      const FieldDef('name', 'Item', strong: true, subKey: 'item', inForm: false),
      const FieldDef('qty', 'Qty', type: FT.number, required: true, min: 1),
      const FieldDef('vendor', 'Suggested Vendor', type: FT.select, options: kVendors, required: true),
      const FieldDef('estCost', 'Est. Cost', type: FT.money, required: true, min: 1),
      const FieldDef('requiredBy', 'Required By', type: FT.date, required: true),
      const FieldDef('status', 'Status', type: FT.badge, options: ['Draft', 'Pending Approval', 'Approved', 'Rejected']),
    ],
    actions: [
      _submit('suggPurchase'),
      _approve('suggPurchase', event: 'PurchaseRequisitionCreated', target: 'Chain', api: ErpApi.chainPurchaseRequest),
      _reject('suggPurchase'),
    ],
  ),
  'suggMfg': EntityDef(
    id: 'suggMfg',
    singular: 'Manufacturing Suggestion',
    plural: 'Suggested Manufacturing Orders',
    module: 'Material Requirement Planning',
    prefix: 'SM-',
    filters: ['workCenter', 'status'],
    approvalLabel: 'Manufacturing Suggestion',
    emptyMessage: 'No manufacturing suggestions match your search or filters.',
    beforeSave: _deriveItem,
    defaults: () => {'status': 'Pending Approval', 'dueDate': dOff(10), 'workCenter': kWorkCenters[3]},
    title: (r) => '${r['item']} — Qty ${r['qty']}',
    subtitle: (r) => '${r['name']} · ${r['workCenter']}',
    fields: [
      const FieldDef('code', 'Suggestion ID', inForm: false),
      FieldDef('item', 'Item', type: FT.select, options: itemCodes().where((c) => c.startsWith('SA') || c.startsWith('FG')).toList(), required: true, inTable: false, optionLabel: itemLabel),
      const FieldDef('name', 'Item', strong: true, subKey: 'item', inForm: false),
      const FieldDef('qty', 'Qty', type: FT.number, required: true, min: 1),
      const FieldDef('dueDate', 'Due Date', type: FT.date, required: true),
      const FieldDef('workCenter', 'Work Center', type: FT.select, options: kWorkCenters, required: true),
      const FieldDef('workOrder', 'Work Order', inForm: false),
      const FieldDef('status', 'Status', type: FT.badge, options: ['Draft', 'Pending Approval', 'Approved', 'Released', 'Rejected']),
    ],
    actions: [
      _submit('suggMfg'),
      _approve('suggMfg'),
      _reject('suggMfg'),
      ActionDef(
        label: 'Release to Make',
        icon: Icons.rocket_launch_outlined,
        primary: true,
        visible: (r) => _is(r, 'Approved'),
        run: (c, r) async {
          final wo = 'WO-${8850 + _s(c).list('suggMfg').where((x) => '${x['workOrder'] ?? ''}'.isNotEmpty).length}';
          _s(c).setStatus('suggMfg', '${r['code']}', 'Released',
              note: 'Released to Make as $wo',
              event: 'PlannedOrderReleased',
              target: 'Make',
              api: ErpApi.makeReleasePlan,
              patch: {'workOrder': wo});
          c.toast('Planned order released to Make as $wo.');
        },
      ),
    ],
  ),
  'suggTransfer': EntityDef(
    id: 'suggTransfer',
    singular: 'Transfer Suggestion',
    plural: 'Suggested Stock Transfers',
    module: 'Material Requirement Planning',
    prefix: 'ST-',
    filters: ['to', 'status'],
    approvalLabel: 'Transfer Suggestion',
    emptyMessage: 'No transfer suggestions match your search or filters.',
    beforeSave: _deriveItem,
    defaults: () => {'status': 'Pending Approval', 'requiredBy': dOff(7), 'from': kLocations[0], 'to': kLocations[3]},
    title: (r) => '${r['item']} — ${r['from']} → ${r['to']}',
    subtitle: (r) => '${r['name']}',
    fields: [
      const FieldDef('code', 'Suggestion ID', inForm: false),
      FieldDef('item', 'Item', type: FT.select, options: itemCodes('Finished Good'), required: true, inTable: false, optionLabel: itemLabel),
      const FieldDef('name', 'Item', strong: true, subKey: 'item', inForm: false),
      const FieldDef('qty', 'Qty', type: FT.number, required: true, min: 1),
      const FieldDef('from', 'From', type: FT.select, options: kLocations, required: true),
      const FieldDef('to', 'To', type: FT.select, options: kLocations, required: true),
      const FieldDef('requiredBy', 'Required By', type: FT.date, required: true),
      const FieldDef('status', 'Status', type: FT.badge, options: ['Draft', 'Pending Approval', 'Approved', 'Rejected']),
    ],
    actions: [
      _submit('suggTransfer'),
      _approve('suggTransfer', event: 'TransferRequested', target: 'Chain', api: ErpApi.chainTransfer),
      _reject('suggTransfer'),
    ],
  ),

  // ───────────────────────── Supply · MPS ─────────────────────────
  'mps': EntityDef(
    id: 'mps',
    singular: 'MPS Plan',
    plural: 'Master Production Schedule',
    module: 'Master Production Scheduling',
    prefix: 'MPS-',
    filters: ['period', 'status'],
    approvalLabel: 'MPS Plan',
    emptyMessage: 'No MPS plans match your search or filters.',
    beforeSave: _deriveItem,
    defaults: () => {'period': monthLabel(1), 'status': 'Draft', 'existingOrders': 0},
    title: (r) => '${r['item']} · ${r['period']}',
    subtitle: (r) => '${r['name']}',
    fields: [
      const FieldDef('code', 'Plan ID', inForm: false),
      FieldDef('item', 'Item', type: FT.select, options: itemCodes('Finished Good'), required: true, inTable: false, optionLabel: itemLabel),
      const FieldDef('name', 'Item', strong: true, subKey: 'item', inForm: false),
      FieldDef('period', 'Period', type: FT.select, options: [monthLabel(0), monthLabel(1), monthLabel(2), monthLabel(3)], required: true),
      const FieldDef('demandForecast', 'Forecast Demand', type: FT.number, required: true, min: 0),
      const FieldDef('existingOrders', 'Customer Orders', type: FT.number, min: 0),
      const FieldDef('mpsQty', 'MPS Qty', type: FT.number, required: true, min: 1),
      const FieldDef('status', 'Status', type: FT.badge, options: ['Draft', 'Pending Approval', 'Firmed', 'Released', 'Rejected']),
    ],
    actions: [
      _submit('mps'),
      ActionDef(
        label: 'Firm Plan',
        icon: Icons.lock_outline,
        primary: true,
        approval: true,
        visible: (r) => _is(r, 'Pending Approval'),
        run: (c, r) async {
          _s(c).setStatus('mps', '${r['code']}', 'Firmed', note: 'MPS plan firmed', event: 'MPSFirmed', target: 'Make', api: ErpApi.makeCreatePlan);
          c.toast('${r['item']} ${r['period']} firmed. MPSFirmed published to Make.');
        },
      ),
      _reject('mps'),
      ActionDef(
        label: 'Release to MRP & Make',
        icon: Icons.rocket_launch_outlined,
        primary: true,
        visible: (r) => _is(r, 'Firmed'),
        run: (c, r) async {
          _s(c).setStatus('mps', '${r['code']}', 'Released', note: 'Released to MRP and Make', event: 'MPSReleased', target: 'Make', api: ErpApi.makeReleasePlan);
          c.toast('${r['item']} ${r['period']} released to MRP and Make.');
        },
      ),
      ActionDef(
        label: 'Unfirm',
        icon: Icons.lock_open_outlined,
        visible: (r) => _is(r, 'Firmed'),
        confirm: 'The plan goes back to Draft and can be changed again.',
        run: (c, r) async {
          _s(c).setStatus('mps', '${r['code']}', 'Draft', note: 'MPS plan unfirmed');
          c.toast('${r['item']} ${r['period']} returned to Draft.');
        },
      ),
    ],
  ),
  'atp': EntityDef(
    id: 'atp',
    singular: 'ATP Line',
    plural: 'Available-to-Promise',
    module: 'Master Production Scheduling',
    prefix: 'ATP-',
    canAdd: false,
    canEdit: false,
    canDelete: false,
    filters: ['period'],
    title: (r) => '${r['item']} · ${r['period']}',
    subtitle: (r) => '${r['name']}',
    fields: [
      const FieldDef('code', 'Line', inForm: false),
      const FieldDef('name', 'Item', strong: true, subKey: 'item'),
      const FieldDef('period', 'Period'),
      const FieldDef('onHand', 'On Hand', type: FT.number),
      const FieldDef('receipts', 'Scheduled Receipts', type: FT.number),
      const FieldDef('mpsSupply', 'MPS Supply', type: FT.number),
      const FieldDef('committed', 'Committed Orders', type: FT.number),
      FieldDef('atp', 'Available to Promise', type: FT.number, compute: _atpOf),
      FieldDef('status', 'Status', type: FT.badge, compute: (r) => _atpOf(r) >= 0 ? 'Covered' : 'Short'),
    ],
  ),

  // ───────────────────────── Capacity ─────────────────────────
  'machines': EntityDef(
    id: 'machines',
    singular: 'Machine',
    plural: 'Machine Capacity',
    module: 'Capacity Planning',
    prefix: 'MC-',
    filters: ['workCenter', 'status'],
    defaults: () => {'workCenter': kWorkCenters[0], 'availableHrsWeek': 48, 'plannedHrsWeek': 0},
    title: (r) => '${r['machine']}',
    subtitle: (r) => '${r['workCenter']}',
    fields: [
      const FieldDef('code', 'Machine ID', inForm: false),
      const FieldDef('machine', 'Machine', required: true, strong: true),
      const FieldDef('workCenter', 'Work Center', type: FT.select, options: kWorkCenters, required: true),
      const FieldDef('availableHrsWeek', 'Available Hrs / Week', type: FT.number, required: true, min: 1),
      const FieldDef('plannedHrsWeek', 'Planned Hrs / Week', type: FT.number, required: true, min: 0),
      FieldDef('util', 'Utilization', type: FT.progress, inForm: false, compute: _utilOf),
      FieldDef('status', 'Status', type: FT.badge, inForm: false, compute: (r) => capacityStatus(_utilOf(r))),
    ],
  ),
  'workCenters': EntityDef(
    id: 'workCenters',
    singular: 'Work Center',
    plural: 'Work Center Capacity',
    module: 'Capacity Planning',
    prefix: 'WC-',
    filters: ['plant', 'status'],
    defaults: () => {'plant': kPlants[1], 'availableHrsWeek': 112, 'plannedHrsWeek': 0},
    title: (r) => '${r['workCenter']}',
    subtitle: (r) => '${r['plant']}',
    fields: [
      const FieldDef('code', 'Work Center ID', inForm: false),
      const FieldDef('workCenter', 'Work Center', required: true, strong: true),
      const FieldDef('plant', 'Plant', type: FT.select, options: kPlants, required: true),
      const FieldDef('availableHrsWeek', 'Available Hrs / Week', type: FT.number, required: true, min: 1),
      const FieldDef('plannedHrsWeek', 'Planned Hrs / Week', type: FT.number, required: true, min: 0),
      FieldDef('freeHrs', 'Free Hrs', type: FT.number, inForm: false, compute: (r) => numOf(r['availableHrsWeek']) - numOf(r['plannedHrsWeek'])),
      FieldDef('util', 'Load', type: FT.progress, inForm: false, compute: _utilOf),
      FieldDef('status', 'Status', type: FT.badge, inForm: false, compute: (r) => capacityStatus(_utilOf(r))),
    ],
    actions: [
      ActionDef(
        label: 'Raise Capacity Exception',
        icon: Icons.warning_amber_outlined,
        visible: (r) => _utilOf(r) >= PlanSettings.overloadPct,
        run: (c, r) async {
          final s = _s(c);
          s.add('exceptions', {
            'type': 'Capacity Overload',
            'entity': '${r['workCenter']}',
            'detail': 'Planned load ${r['plannedHrsWeek']} hrs vs ${r['availableHrsWeek']} hrs available',
            'severity': 'High',
            'owner': s.userName,
            'raised': dOff(0),
            'status': 'Open',
          });
          c.toast('Capacity exception raised for ${r['workCenter']}.');
        },
      ),
    ],
  ),
  'resources': EntityDef(
    id: 'resources',
    singular: 'Resource Plan',
    plural: 'Workforce Planning',
    module: 'Capacity Planning',
    prefix: 'RS-',
    filters: ['status'],
    defaults: () => {'workCenter': kWorkCenters[0], 'required': 1, 'available': 1},
    title: (r) => '${r['resource']}',
    subtitle: (r) => '${r['workCenter']}',
    fields: [
      const FieldDef('code', 'Plan ID', inForm: false),
      const FieldDef('resource', 'Resource / Skill', required: true, strong: true),
      const FieldDef('workCenter', 'Work Center', required: true),
      const FieldDef('required', 'Required', type: FT.number, required: true, min: 0),
      const FieldDef('available', 'Available (HRMS)', type: FT.number, required: true, min: 0),
      FieldDef('gap', 'Gap', type: FT.number, inForm: false, compute: (r) => (numOf(r['required']) - numOf(r['available'])).clamp(0, 9999)),
      FieldDef('status', 'Status', type: FT.badge, inForm: false, compute: (r) => numOf(r['required']) > numOf(r['available']) ? 'Understaffed' : 'Adequate'),
    ],
    actions: [
      ActionDef(
        label: 'Request Hiring / Overtime',
        icon: Icons.person_add_alt_outlined,
        visible: (r) => numOf(r['required']) > numOf(r['available']),
        run: (c, r) async {
          _s(c).emit('WorkforceRequestRaised', 'HRMS', doc: '${r['code']}', api: ErpApi.hrmsJobOpening);
          _s(c).audit('Requested workforce cover', '${r['resource']}', 'Capacity Planning');
          c.toast('Workforce request for ${r['resource']} sent to HRMS.');
        },
      ),
    ],
  ),
  'shifts': EntityDef(
    id: 'shifts',
    singular: 'Shift Pattern',
    plural: 'Shift Patterns',
    module: 'Capacity Planning',
    prefix: 'SF-',
    canAdd: false,
    canDelete: false,
    filters: ['plant', 'status'],
    title: (r) => '${r['shift']}',
    subtitle: (r) => '${r['plant']}',
    fields: const [
      FieldDef('code', 'Shift ID', inForm: false),
      FieldDef('shift', 'Shift', strong: true, inForm: false),
      FieldDef('plant', 'Plant', inForm: false),
      FieldDef('hours', 'Hours / Day', type: FT.number),
      FieldDef('days', 'Working Days'),
      FieldDef('headcount', 'Headcount', type: FT.number),
      FieldDef('source', 'Source', inForm: false),
      FieldDef('status', 'Status', type: FT.badge, inForm: false),
    ],
  ),

  // ───────────────────────── Inventory planning ─────────────────────────
  'invPolicies': EntityDef(
    id: 'invPolicies',
    singular: 'Inventory Policy',
    plural: 'Safety Stock & Reorder Policies',
    module: 'Inventory Planning',
    prefix: 'IP-',
    filters: ['abc', 'policy', 'status'],
    beforeSave: _deriveItem,
    emptyMessage: 'No inventory policies match your search or filters.',
    defaults: () => {'abc': 'B', 'policy': 'Reorder Point'},
    title: (r) => '${r['item']} — ${r['name']}',
    subtitle: (r) => '${r['policy']} policy',
    fields: [
      const FieldDef('code', 'Policy ID', inForm: false),
      FieldDef('item', 'Item', type: FT.select, options: itemCodes().where((c) => !c.startsWith('SA')).toList(), required: true, inTable: false, optionLabel: itemLabel),
      const FieldDef('name', 'Item', strong: true, subKey: 'item', inForm: false),
      const FieldDef('abc', 'ABC', type: FT.select, options: ['A', 'B', 'C']),
      const FieldDef('policy', 'Policy', type: FT.select, options: ['Reorder Point', 'Min-Max', 'Periodic Review', 'Make-to-Order'], required: true),
      const FieldDef('onHand', 'On Hand (Chain)', type: FT.number, required: true, min: 0),
      const FieldDef('safetyStock', 'Safety Stock', type: FT.number, required: true, min: 0),
      const FieldDef('reorderPoint', 'Reorder Point', type: FT.number, required: true, min: 0),
      const FieldDef('maxQty', 'Max Qty', type: FT.number, required: true, min: 0),
      const FieldDef('leadTime', 'Lead Time (days)', type: FT.number, min: 0),
      FieldDef('cover', 'Days of Cover', type: FT.number, inForm: false, compute: (r) => numOf(r['dailyUse']) <= 0 ? 0 : (numOf(r['onHand']) / numOf(r['dailyUse'])).round()),
      FieldDef('status', 'Stock Status', type: FT.badge, inForm: false, compute: _stockStatus),
      const FieldDef('dailyUse', 'Avg Daily Usage', type: FT.number, inTable: false, min: 0),
    ],
    actions: [
      ActionDef(
        label: 'Raise Replenishment',
        icon: Icons.local_shipping_outlined,
        primary: true,
        visible: (r) => _stockStatus(r) == 'Critical' || _stockStatus(r) == 'Reorder',
        run: (c, r) async {
          final s = _s(c);
          final qty = numOf(r['maxQty']) - numOf(r['onHand']);
          s.add('suggPurchase', {
            'item': r['item'],
            'name': r['name'],
            'qty': qty,
            'vendor': kVendors[0],
            'estCost': qty * (itemOf('${r['item']}')?.rate ?? 100),
            'requiredBy': dOff(numOf(r['leadTime']) + 2),
            'status': 'Pending Approval',
          }, note: 'Created from inventory policy ${r['code']}');
          c.toast('Purchase suggestion for $qty × ${r['name']} added to the approval queue.');
        },
      ),
    ],
  ),
  'replenish': EntityDef(
    id: 'replenish',
    singular: 'Replenishment',
    plural: 'Warehouse & Store Replenishment',
    module: 'Inventory Planning',
    prefix: 'RP-',
    filters: ['locationType', 'status'],
    approvalLabel: 'Replenishment',
    beforeSave: _deriveItem,
    emptyMessage: 'No replenishment lines match your search or filters.',
    defaults: () => {'location': kLocations[3], 'locationType': 'Retail Store', 'source': 'Finished Goods (WH-FG)', 'status': 'Suggested'},
    title: (r) => '${r['item']} → ${r['location']}',
    subtitle: (r) => '${r['name']}',
    fields: [
      const FieldDef('code', 'Line ID', inForm: false),
      const FieldDef('location', 'Location', type: FT.select, options: kLocations, required: true, strong: true, subKey: 'locationType'),
      const FieldDef('locationType', 'Type', type: FT.select, options: ['Retail Store', 'Warehouse', 'Plant Stock'], inTable: false),
      FieldDef('item', 'Item', type: FT.select, options: itemCodes('Finished Good'), required: true, inTable: false, optionLabel: itemLabel),
      const FieldDef('name', 'Item', inForm: false, subKey: 'item'),
      const FieldDef('onHand', 'On Hand', type: FT.number, required: true, min: 0),
      const FieldDef('minQty', 'Min', type: FT.number, required: true, min: 0),
      const FieldDef('maxQty', 'Max', type: FT.number, required: true, min: 1),
      FieldDef('suggestedQty', 'Suggested Qty', type: FT.number, inForm: false, compute: (r) => numOf(r['onHand']) < numOf(r['minQty']) ? numOf(r['maxQty']) - numOf(r['onHand']) : 0),
      const FieldDef('source', 'Supply From', type: FT.select, options: ['Finished Goods (WH-FG)', 'Main Stores (WH-STR)', 'Bonded Stores (WH-STR2)', 'Make (new production)']),
      const FieldDef('status', 'Status', type: FT.badge, options: ['Suggested', 'Pending Approval', 'Approved', 'Rejected']),
    ],
    actions: [
      ActionDef(
        label: 'Submit for Approval',
        icon: Icons.send_outlined,
        visible: (r) => _is(r, 'Suggested'),
        run: (c, r) async {
          _s(c).setStatus('replenish', '${r['code']}', 'Pending Approval', note: 'Submitted for approval');
          c.toast('${r['code']} submitted for approval.');
        },
      ),
      _approve('replenish', event: 'ReplenishmentRequested', target: 'Chain', api: ErpApi.chainTransfer),
      _reject('replenish'),
    ],
  ),

  // ───────────────────────── Procurement ─────────────────────────
  'vendorPlan': EntityDef(
    id: 'vendorPlan',
    singular: 'Vendor Plan',
    plural: 'Vendor Planning',
    module: 'Procurement Planning',
    prefix: 'VP-',
    filters: ['category', 'status'],
    defaults: () => {'category': 'Steel, Paint & Packing', 'leadTime': 7, 'onTimePct': 90, 'plannedOrders': 1, 'rating': 4.0},
    title: (r) => '${r['vendor']}',
    subtitle: (r) => '${r['category']}',
    fields: [
      const FieldDef('code', 'Vendor ID', inForm: false),
      const FieldDef('vendor', 'Vendor', required: true, strong: true),
      const FieldDef('category', 'Category', type: FT.select, options: ['Steel, Paint & Packing', 'Castings', 'Motors & Electrical', 'Fasteners & Bearings', 'Job Workers'], required: true),
      const FieldDef('plannedOrders', 'Planned Orders', type: FT.number, min: 0),
      const FieldDef('leadTime', 'Lead Time (days)', type: FT.number, required: true, min: 1),
      const FieldDef('onTimePct', 'On-Time Delivery', type: FT.progress, min: 0, max: 100),
      const FieldDef('rating', 'Rating', type: FT.decimal, min: 0, max: 5),
      FieldDef('status', 'Tier', type: FT.badge, inForm: false, compute: (r) => dblOf(r['onTimePct']) >= 90 ? 'Preferred' : 'Standard'),
    ],
  ),
  'openPOs': EntityDef(
    id: 'openPOs',
    singular: 'Open Purchase Order',
    plural: 'Open PO Coverage',
    module: 'Procurement Planning',
    prefix: 'PO-',
    canAdd: false,
    canEdit: false,
    canDelete: false,
    filters: ['vendor', 'status'],
    emptyMessage: 'No open purchase orders found.',
    title: (r) => '${r['code']} — ${r['name']}',
    subtitle: (r) => '${r['vendor']}',
    fields: [
      const FieldDef('code', 'PO No.', strong: true),
      const FieldDef('vendor', 'Vendor'),
      const FieldDef('name', 'Item', subKey: 'item'),
      const FieldDef('qty', 'Qty', type: FT.number),
      const FieldDef('received', 'Received', type: FT.number),
      const FieldDef('promised', 'Promised Date', type: FT.date),
      FieldDef('delay', 'Delay (days)', type: FT.number, compute: (r) {
        final p = parseAnyDate(r['promised']);
        final e = parseAnyDate(r['expected']);
        if (p == null || e == null) return 0;
        return e.difference(p).inDays.clamp(0, 999);
      }),
      const FieldDef('status', 'Status', type: FT.badge, options: ['On Track', 'Delayed', 'Partially Received']),
    ],
    actions: [
      ActionDef(
        label: 'Expedite with Vendor',
        icon: Icons.bolt_outlined,
        visible: (r) => _is(r, 'Delayed'),
        run: (c, r) async {
          _s(c).emit('ExpediteRequested', 'Chain', doc: '${r['code']}', api: ErpApi.chainExpedite);
          _s(c).audit('Requested expedite', '${r['code']}', 'Procurement Planning');
          c.toast('Expedite request for ${r['code']} sent to Chain.');
        },
      ),
    ],
  ),

  // ───────────────────────── Scheduling ─────────────────────────
  'schedDaily': EntityDef(
    id: 'schedDaily',
    singular: 'Scheduled Operation',
    plural: 'Daily Schedule',
    module: 'Production Scheduling',
    prefix: 'SCH-',
    filters: ['workCenter', 'status'],
    emptyMessage: 'Nothing scheduled for the selected filters.',
    defaults: () => {'date': dOff(1), 'workCenter': kWorkCenters[3], 'shift': kShifts[0], 'status': 'Scheduled'},
    title: (r) => '${r['workOrder']} — ${r['item']}',
    subtitle: (r) => '${r['workCenter']} · ${fmtDate(r['date'])}',
    fields: [
      const FieldDef('code', 'Slot', inForm: false),
      const FieldDef('date', 'Date', type: FT.date, required: true),
      const FieldDef('workOrder', 'Work Order', required: true, strong: true, hint: 'e.g. WO-8844'),
      FieldDef('item', 'Item', type: FT.select, options: itemCodes().where((c) => c.startsWith('FG') || c.startsWith('SA')).toList(), required: true, optionLabel: itemLabel),
      const FieldDef('workCenter', 'Work Center', type: FT.select, options: kWorkCenters, required: true),
      const FieldDef('qty', 'Qty', type: FT.number, required: true, min: 1),
      const FieldDef('shift', 'Shift', type: FT.select, options: kShifts),
      const FieldDef('status', 'Status', type: FT.badge, options: ['Draft', 'Scheduled', 'In Progress', 'Delayed', 'Completed']),
    ],
    actions: [
      ActionDef(
        label: 'Publish to Make',
        icon: Icons.publish_outlined,
        primary: true,
        visible: (r) => _is(r, 'Draft'),
        run: (c, r) async {
          _s(c).setStatus('schedDaily', '${r['code']}', 'Scheduled',
              note: 'Published to Make', event: 'ScheduleReleased', target: 'Make', api: ErpApi.makeSchedule);
          c.toast('${r['workOrder']} published to the Make scheduling board.');
        },
      ),
      ActionDef(
        label: 'Flag as Delayed',
        icon: Icons.schedule_outlined,
        visible: (r) => _is(r, 'Scheduled') || _is(r, 'In Progress'),
        run: (c, r) async {
          final s = _s(c);
          s.setStatus('schedDaily', '${r['code']}', 'Delayed', note: 'Flagged as delayed');
          s.add('exceptions', {
            'type': 'Work Order Delay',
            'entity': '${r['workOrder']}',
            'detail': '${r['workOrder']} on ${r['workCenter']} is behind plan',
            'severity': 'Medium',
            'owner': s.userName,
            'raised': dOff(0),
            'status': 'Open',
          });
          c.toast('${r['workOrder']} flagged as delayed. Exception raised.');
        },
      ),
    ],
  ),
  'schedWeekly': EntityDef(
    id: 'schedWeekly',
    singular: 'Weekly Plan',
    plural: 'Weekly Schedule',
    module: 'Production Scheduling',
    prefix: 'WK-',
    filters: ['status'],
    defaults: () => {'status': 'Draft'},
    title: (r) => '${r['week']}',
    subtitle: (r) => '${r['workCenters']}',
    fields: const [
      FieldDef('code', 'Plan ID', inForm: false),
      FieldDef('week', 'Week', required: true, strong: true, hint: 'e.g. Week 51 (14–20 Dec)'),
      FieldDef('workOrders', 'Work Orders', type: FT.number, required: true, min: 0),
      FieldDef('totalQty', 'Total Qty', type: FT.number, required: true, min: 0),
      FieldDef('workCenters', 'Work Centers', required: true, full: true),
      FieldDef('status', 'Status', type: FT.badge, options: ['Draft', 'Planned', 'In Progress', 'Completed']),
    ],
  ),
  'schedMonthly': EntityDef(
    id: 'schedMonthly',
    singular: 'Monthly Plan',
    plural: 'Monthly Schedule',
    module: 'Production Scheduling',
    prefix: 'MN-',
    filters: ['status'],
    defaults: () => {'status': 'Draft'},
    title: (r) => '${r['month']}',
    subtitle: (r) => 'Capacity utilization ${r['capacityUtil']}%',
    fields: const [
      FieldDef('code', 'Plan ID', inForm: false),
      FieldDef('month', 'Month', required: true, strong: true),
      FieldDef('plannedWorkOrders', 'Planned Work Orders', type: FT.number, required: true, min: 0),
      FieldDef('plannedQty', 'Planned Qty', type: FT.number, required: true, min: 0),
      FieldDef('capacityUtil', 'Capacity Utilization', type: FT.progress, min: 0, max: 100),
      FieldDef('status', 'Status', type: FT.badge, options: ['Draft', 'Planned', 'In Progress', 'Completed']),
    ],
  ),
  'calEvents': EntityDef(
    id: 'calEvents',
    singular: 'Calendar Event',
    plural: 'Planning Calendar Events',
    module: 'Planning Calendar',
    prefix: 'CE-',
    filters: ['type'],
    defaults: () => {'date': dOff(1), 'type': 'Planning'},
    title: (r) => '${r['event']}',
    subtitle: (r) => '${r['type']} · ${fmtDate(r['date'])}',
    fields: const [
      FieldDef('code', 'Event ID', inForm: false),
      FieldDef('date', 'Date', type: FT.date, required: true),
      FieldDef('event', 'Event', required: true, strong: true, full: true),
      FieldDef('type', 'Type', type: FT.select, options: ['MRP', 'Schedule', 'Shortage', 'Procurement', 'Planning', 'Holiday', 'Maintenance', 'Shift Change'], required: true),
      FieldDef('source', 'Source', inForm: false),
    ],
  ),

  // ───────────────────────── S&OP ─────────────────────────
  'scenarios': EntityDef(
    id: 'scenarios',
    singular: 'Scenario',
    plural: 'What-if Scenarios',
    module: 'S&OP Scenarios',
    prefix: 'SC-',
    filters: ['type', 'status'],
    approvalLabel: 'Scenario',
    emptyMessage: 'No scenarios yet. Create one to test a demand or capacity change.',
    defaults: () => {'type': 'Demand Surge', 'status': 'Draft', 'demandChange': 10, 'capacityChange': 0, 'leadTimeChange': 0, 'owner': 'Anita Deshmukh'},
    title: (r) => '${r['name']}',
    subtitle: (r) => '${r['type']}',
    fields: const [
      FieldDef('code', 'Scenario ID', inForm: false),
      FieldDef('name', 'Scenario', required: true, strong: true, full: true),
      FieldDef('type', 'Type', type: FT.select, options: ['Demand Surge', 'Demand Drop', 'Capacity Loss', 'Supplier Delay', 'New Product Launch', 'Custom'], required: true),
      FieldDef('demandChange', 'Demand Change (%)', type: FT.number, min: -100, max: 300),
      FieldDef('capacityChange', 'Capacity Change (%)', type: FT.number, min: -100, max: 300),
      FieldDef('leadTimeChange', 'Supplier Lead Time (+days)', type: FT.number, min: -30, max: 90),
      FieldDef('serviceLevel', 'Service Level', type: FT.progress, inForm: false),
      FieldDef('costImpact', 'Cost Impact', type: FT.money, inForm: false),
      FieldDef('owner', 'Owner', type: FT.select, options: kOwners, inTable: false),
      FieldDef('status', 'Status', type: FT.badge, options: ['Draft', 'Simulated', 'Pending Approval', 'Approved', 'Rejected']),
    ],
    actions: [
      ActionDef(
        label: 'Run Simulation',
        icon: Icons.play_circle_outline,
        primary: true,
        visible: (r) => _is(r, 'Draft'),
        run: (c, r) async {
          final dem = dblOf(r['demandChange']);
          final cap = dblOf(r['capacityChange']);
          final lt = dblOf(r['leadTimeChange']);
          var svc = 96 - (dem > cap ? (dem - cap) * 0.45 : 0) - lt * 0.35;
          svc = svc.clamp(55, 99).toDouble();
          final cost = ((dem.abs() * 42000) + (lt.abs() * 18000) + (cap < 0 ? cap.abs() * 36000 : 0)).round();
          _s(c).setStatus('scenarios', '${r['code']}', 'Simulated',
              note: 'Simulation run', patch: {'serviceLevel': double.parse(svc.toStringAsFixed(1)), 'costImpact': cost});
          c.toast('${r['name']} simulated: service level ${svc.toStringAsFixed(1)}%.');
        },
      ),
      ActionDef(
        label: 'Submit for Approval',
        icon: Icons.send_outlined,
        visible: (r) => _is(r, 'Simulated') || _is(r, 'Rejected'),
        run: (c, r) async {
          _s(c).setStatus('scenarios', '${r['code']}', 'Pending Approval', note: 'Submitted for S&OP approval');
          c.toast('${r['name']} submitted for approval.');
        },
      ),
      _approve('scenarios', event: 'ScenarioAdopted', target: 'Reporting', api: ErpApi.planInternal, label: 'Adopt as Plan'),
      _reject('scenarios'),
    ],
  ),
  'sopCycle': EntityDef(
    id: 'sopCycle',
    singular: 'S&OP Step',
    plural: 'S&OP Cycle',
    module: 'S&OP Scenarios',
    prefix: 'SOP-',
    filters: ['status'],
    canAdd: false,
    canDelete: false,
    title: (r) => '${r['step']}',
    subtitle: (r) => 'Owner ${r['owner']}',
    fields: [
      const FieldDef('code', 'Step ID', inForm: false),
      const FieldDef('step', 'Step', strong: true, inForm: false),
      const FieldDef('owner', 'Owner', type: FT.select, options: kOwners),
      const FieldDef('dueDate', 'Due Date', type: FT.date, required: true),
      const FieldDef('output', 'Output', inForm: false, inTable: false),
      const FieldDef('notes', 'Notes', type: FT.longText, full: true, inTable: false),
      const FieldDef('status', 'Status', type: FT.badge, options: ['Pending', 'In Progress', 'Completed']),
    ],
    actions: [
      ActionDef(
        label: 'Start Step',
        icon: Icons.play_arrow_outlined,
        visible: (r) => _is(r, 'Pending'),
        run: (c, r) async {
          _s(c).setStatus('sopCycle', '${r['code']}', 'In Progress', note: 'Step started');
          c.toast('${r['step']} started.');
        },
      ),
      ActionDef(
        label: 'Complete Step',
        icon: Icons.check,
        primary: true,
        visible: (r) => _is(r, 'In Progress'),
        run: (c, r) async {
          _s(c).setStatus('sopCycle', '${r['code']}', 'Completed', note: 'Step completed');
          c.toast('${r['step']} completed.');
        },
      ),
    ],
  ),

  // ───────────────────────── Exceptions ─────────────────────────
  'exceptions': EntityDef(
    id: 'exceptions',
    singular: 'Exception',
    plural: 'Planning Exceptions',
    module: 'Exception Management',
    prefix: 'EXC-',
    filters: ['type', 'severity', 'status'],
    emptyMessage: 'No exceptions match your search or filters.',
    defaults: () => {'type': 'Material Shortage', 'severity': 'Medium', 'status': 'Open', 'raised': dOff(0), 'owner': 'Anita Deshmukh'},
    title: (r) => '${r['code']} — ${r['type']}',
    subtitle: (r) => '${r['entity']}',
    fields: [
      const FieldDef('code', 'Exception ID', inForm: false),
      const FieldDef('type', 'Type', type: FT.select, options: ['Material Shortage', 'Capacity Overload', 'Late Vendor Delivery', 'Forecast Deviation', 'Work Order Delay', 'Resource Gap', 'Integration Failure', 'Reconciliation Mismatch'], required: true),
      const FieldDef('entity', 'Entity', required: true, strong: true, hint: 'e.g. RM-1010 — Copper Wire 2.5 sq mm'),
      const FieldDef('detail', 'Detail', type: FT.longText, required: true, full: true),
      const FieldDef('severity', 'Severity', type: FT.badge, options: ['High', 'Medium', 'Low']),
      const FieldDef('owner', 'Owner', type: FT.select, options: kOwners),
      const FieldDef('raised', 'Raised', type: FT.date),
      const FieldDef('status', 'Status', type: FT.badge, options: ['Open', 'Under Review', 'Escalated', 'Resolved']),
    ],
    actions: [
      ActionDef(
        label: 'Acknowledge',
        icon: Icons.visibility_outlined,
        visible: (r) => _is(r, 'Open'),
        run: (c, r) async {
          _s(c).setStatus('exceptions', '${r['code']}', 'Under Review', note: 'Acknowledged by ${_s(c).userName}');
          c.toast('${r['code']} is now under review.');
        },
      ),
      ActionDef(
        label: 'Escalate',
        icon: Icons.trending_up,
        visible: (r) => _is(r, 'Open') || _is(r, 'Under Review'),
        run: (c, r) async {
          _s(c).setStatus('exceptions', '${r['code']}', 'Escalated', note: 'Escalated to Supply Chain Manager');
          _s(c).pushNotification('${r['code']} escalated', '${r['type']} — ${r['entity']}', 'exceptions');
          c.toast('${r['code']} escalated to the Supply Chain Manager.');
        },
      ),
      ActionDef(
        label: 'Resolve',
        icon: Icons.check_circle_outline,
        primary: true,
        visible: (r) => !_is(r, 'Resolved'),
        run: (c, r) async {
          _s(c).setStatus('exceptions', '${r['code']}', 'Resolved', note: 'Resolved by ${_s(c).userName}');
          c.toast('${r['code']} resolved.');
        },
      ),
    ],
  ),

  // ───────────────────────── Integration hub ─────────────────────────
  'events': EntityDef(
    id: 'events',
    singular: 'Integration Event',
    plural: 'Integration Events',
    module: 'Integration Hub',
    prefix: 'EVT-',
    canAdd: false,
    canEdit: false,
    canDelete: false,
    filters: ['direction', 'target', 'status'],
    emptyMessage: 'No integration events match your search or filters.',
    title: (r) => '${r['code']} — ${r['event']}',
    subtitle: (r) => '${r['source']} → ${r['target']}',
    pageSize: 15,
    fields: const [
      FieldDef('code', 'Event ID', strong: true),
      FieldDef('event', 'Event'),
      FieldDef('direction', 'Direction', type: FT.badge, options: ['Outbound', 'Inbound']),
      FieldDef('source', 'Source'),
      FieldDef('target', 'Target'),
      FieldDef('document', 'Document'),
      FieldDef('attempts', 'Attempts', type: FT.number),
      FieldDef('time', 'Time'),
      FieldDef('status', 'Status', type: FT.badge, options: ['Success', 'Processing', 'Retry Pending', 'Failed', 'Dead Letter', 'Reconciliation Required']),
      FieldDef('endpoint', 'Endpoint', inTable: false),
      FieldDef('idempotencyKey', 'Idempotency Key', inTable: false),
      FieldDef('correlationId', 'Correlation ID', inTable: false),
      FieldDef('error', 'Error', inTable: false),
    ],
    actions: [
      ActionDef(
        label: 'Retry',
        icon: Icons.refresh,
        primary: true,
        visible: (r) => _is(r, 'Failed') || _is(r, 'Retry Pending'),
        run: (c, r) async {
          _s(c).retryEvent('${r['code']}');
          c.toast('${r['code']} queued for retry (attempt ${numOf(r['attempts'])}).');
        },
      ),
      ActionDef(
        label: 'Move to Dead Letter',
        icon: Icons.inbox_outlined,
        danger: true,
        confirm: 'The event stops retrying and needs manual action. Its payload reference and error are kept.',
        visible: (r) => _is(r, 'Failed'),
        run: (c, r) async {
          _s(c).setStatus('events', '${r['code']}', 'Dead Letter', note: 'Moved to dead-letter queue');
          c.toast('${r['code']} moved to the dead-letter queue.');
        },
      ),
      ActionDef(
        label: 'Mark Reconciled',
        icon: Icons.fact_check_outlined,
        visible: (r) => _is(r, 'Reconciliation Required') || _is(r, 'Dead Letter'),
        run: (c, r) async {
          _s(c).setStatus('events', '${r['code']}', 'Success', note: 'Reconciled manually by ${_s(c).userName}');
          c.toast('${r['code']} marked as reconciled.');
        },
      ),
    ],
  ),
  'contracts': EntityDef(
    id: 'contracts',
    singular: 'Integration Contract',
    plural: 'Data Contracts',
    module: 'Integration Hub',
    prefix: 'IC-',
    filters: ['target', 'trigger', 'status'],
    emptyMessage: 'No contracts match your search or filters.',
    defaults: () => {'source': 'Plan', 'target': 'Make', 'trigger': 'Event', 'status': 'Draft', 'security': 'JWT (HS256, tenant claims), TLS; Retail uses X-API-Key + X-Tenant', 'retry': 'Exponential backoff, 5 attempts, then dead-letter'},
    title: (r) => '${r['name']}',
    subtitle: (r) => '${r['source']} → ${r['target']}',
    fields: const [
      FieldDef('code', 'Contract ID', inForm: false),
      FieldDef('name', 'Integration Name', required: true, strong: true, full: true),
      FieldDef('source', 'Source Module', type: FT.select, options: ['Plan', 'Make', 'Chain', 'Retail', 'Finance', 'HRMS', 'Sales/CRM', 'Projects'], required: true),
      FieldDef('target', 'Target Module', type: FT.select, options: ['Plan', 'Make', 'Chain', 'Retail', 'Finance', 'HRMS', 'Sales/CRM', 'Projects', 'Reporting'], required: true),
      FieldDef('purpose', 'Business Purpose', type: FT.longText, full: true, inTable: false),
      FieldDef('trigger', 'Trigger', type: FT.select, options: ['Event', 'API', 'Schedule', 'Webhook', 'Batch'], required: true),
      FieldDef('endpoint', 'API / Event', required: true, hint: 'e.g. POST /api/make/v1/work-orders'),
      FieldDef('mapping', 'Mapping', type: FT.longText, full: true, inTable: false),
      FieldDef('workflow', 'Workflow', inTable: false, hint: 'Approval before send'),
      FieldDef('businessRule', 'Business Rule', type: FT.longText, full: true, inTable: false),
      FieldDef('accounting', 'Accounting Impact', inTable: false, hint: 'e.g. None — Plan does not post'),
      FieldDef('inventory', 'Inventory Impact', inTable: false),
      FieldDef('security', 'Security', inTable: false),
      FieldDef('idempotency', 'Idempotency', hint: 'e.g. source_document_id + event_type'),
      FieldDef('retry', 'Retry / Error', inTable: false),
      FieldDef('audit', 'Audit', inTable: false, hint: 'Correlation ID + status history'),
      FieldDef('reconciliation', 'Reconciliation', inTable: false),
      FieldDef('reports', 'Reports', inTable: false),
      FieldDef('owner', 'Owner', type: FT.select, options: kOwners),
      FieldDef('sla', 'SLA', hint: 'e.g. 5 min'),
      FieldDef('status', 'Status', type: FT.badge, options: ['Active', 'Draft', 'Paused']),
    ],
  ),
  'recon': EntityDef(
    id: 'recon',
    singular: 'Reconciliation',
    plural: 'Reconciliation',
    module: 'Integration Hub',
    prefix: 'RC-',
    canAdd: false,
    canEdit: false,
    canDelete: false,
    filters: ['type', 'status'],
    emptyMessage: 'No reconciliation items match your search or filters.',
    title: (r) => '${r['code']} — ${r['type']}',
    subtitle: (r) => '${r['reference']}',
    fields: [
      const FieldDef('code', 'Recon ID', strong: true),
      const FieldDef('type', 'Reconciliation'),
      const FieldDef('reference', 'Document'),
      const FieldDef('compare', 'Compared Against', inTable: false),
      const FieldDef('planned', 'Plan', type: FT.number),
      const FieldDef('actual', 'Actual', type: FT.number),
      FieldDef('variance', 'Variance', type: FT.number, compute: (r) => numOf(r['actual']) - numOf(r['planned'])),
      const FieldDef('owner', 'Owner'),
      const FieldDef('status', 'Status', type: FT.badge, options: ['Matched', 'Exception', 'Resolved']),
    ],
    actions: [
      ActionDef(
        label: 'Resolve Variance',
        icon: Icons.check_circle_outline,
        primary: true,
        visible: (r) => _is(r, 'Exception'),
        run: (c, r) async {
          _s(c).setStatus('recon', '${r['code']}', 'Resolved', note: 'Variance resolved manually by ${_s(c).userName}');
          c.toast('${r['code']} resolved.');
        },
      ),
      ActionDef(
        label: 'Raise Exception',
        icon: Icons.warning_amber_outlined,
        visible: (r) => _is(r, 'Exception'),
        run: (c, r) async {
          final s = _s(c);
          s.add('exceptions', {
            'type': 'Reconciliation Mismatch',
            'entity': '${r['reference']}',
            'detail': '${r['type']}: plan ${r['planned']} vs actual ${r['actual']}',
            'severity': 'Medium',
            'owner': s.userName,
            'raised': dOff(0),
            'status': 'Open',
          });
          c.toast('Exception raised for ${r['code']}.');
        },
      ),
    ],
  ),

  // ───────────────────────── Administration ─────────────────────────
  'audit': EntityDef(
    id: 'audit',
    singular: 'Audit Entry',
    plural: 'Audit Logs',
    module: 'Administration',
    prefix: 'AL-',
    canAdd: false,
    canEdit: false,
    canDelete: false,
    filters: ['module', 'actor'],
    pageSize: 15,
    title: (r) => '${r['action']}',
    subtitle: (r) => '${r['ts']} · ${r['actor']}',
    fields: const [
      FieldDef('ts', 'Timestamp'),
      FieldDef('actor', 'Actor', strong: true),
      FieldDef('action', 'Action'),
      FieldDef('entity', 'Record'),
      FieldDef('module', 'Module'),
      FieldDef('ip', 'IP Address'),
    ],
  ),
  'users': EntityDef(
    id: 'users',
    singular: 'User',
    plural: 'Users',
    module: 'Administration',
    prefix: 'U-',
    filters: ['role', 'status'],
    defaults: () => {'role': kRoles[1], 'plant': kPlants[1], 'status': 'Active'},
    actions: [
      ActionDef(
        label: 'Reset password',
        icon: Icons.lock_reset_rounded,
        visible: (r) => true,
        run: (c, r) => _resetPassword(c, r),
      ),
      ActionDef(
        label: 'Switch off',
        icon: Icons.toggle_on_outlined,
        confirm: 'This person will not be able to sign in until switched on again.',
        visible: (r) => r['status'] == 'Active' && r['name'] != 'Anita Deshmukh',
        run: (c, r) async => _setUserStatus(c, r, 'Inactive'),
      ),
      ActionDef(
        label: 'Switch on',
        icon: Icons.toggle_off_outlined,
        visible: (r) => r['status'] == 'Inactive',
        run: (c, r) async => _setUserStatus(c, r, 'Active'),
      ),
    ],
    title: (r) => '${r['name']}',
    subtitle: (r) => '${r['role']}',
    fields: [
      const FieldDef('code', 'User ID', inForm: false),
      const FieldDef('name', 'Name', required: true, strong: true, subKey: 'email'),
      const FieldDef('email', 'Work Email', required: true, inTable: false),
      FieldDef('role', 'Role', type: FT.select, options: kRoles, required: true),
      const FieldDef('mobile', 'Mobile Number', hint: '9876543210'),
      const FieldDef('password', 'Password', secret: true, required: true, inTable: false, inDetail: false),
      const FieldDef('confirmPassword', 'Confirm Password', secret: true, required: true, matches: 'password', inTable: false, inDetail: false),
      const FieldDef('plant', 'Plant', type: FT.select, options: kPlants, required: true),
      const FieldDef('lastLogin', 'Last Sign-in', inForm: false),
      const FieldDef('status', 'Status', type: FT.badge, options: ['Active', 'Inactive']),
    ],
  ),
  'workflows': EntityDef(
    id: 'workflows',
    singular: 'Approval Workflow',
    plural: 'Approval Workflows',
    module: 'Administration',
    prefix: 'AW-',
    filters: ['status'],
    defaults: () => {'status': 'Active', 'chain': 'Planner → Supply Chain Manager'},
    title: (r) => '${r['name']}',
    subtitle: (r) => '${r['chain']}',
    fields: const [
      FieldDef('code', 'Workflow ID', inForm: false),
      FieldDef('name', 'Applies To', required: true, strong: true),
      FieldDef('chain', 'Approval Chain', required: true, full: true, hint: 'e.g. Planner → Supply Chain Manager → Plant Manager'),
      FieldDef('threshold', 'Threshold (₹)', type: FT.money, min: 0),
      FieldDef('sla', 'Decision SLA (hrs)', type: FT.number, min: 1),
      FieldDef('status', 'Status', type: FT.badge, options: ['Active', 'Inactive']),
    ],
  ),
  'companies': EntityDef(
    id: 'companies',
    singular: 'Company',
    plural: 'Companies',
    module: 'Administration',
    prefix: 'CO-',
    filters: ['status'],
    defaults: () => {'currency': 'INR', 'country': 'India', 'status': 'Active'},
    title: (r) => '${r['company']}',
    subtitle: (r) => '${r['country']} · ${r['currency']}',
    fields: const [
      FieldDef('code', 'Company ID', inForm: false),
      FieldDef('company', 'Legal Entity', required: true, strong: true),
      FieldDef('country', 'Country', required: true),
      FieldDef('currency', 'Base Currency', type: FT.select, options: ['INR', 'USD', 'AED', 'EUR'], required: true),
      FieldDef('plants', 'Plants', type: FT.number, inForm: false),
      FieldDef('status', 'Status', type: FT.badge, options: ['Active', 'Inactive']),
    ],
  ),
  'plants': EntityDef(
    id: 'plants',
    singular: 'Plant',
    plural: 'Plants',
    module: 'Administration',
    prefix: 'PL-',
    filters: ['company', 'status'],
    defaults: () => {'company': kCompanies[0], 'status': 'Active'},
    title: (r) => '${r['plant']}',
    subtitle: (r) => '${r['company']}',
    fields: const [
      FieldDef('code', 'Plant ID', inForm: false),
      FieldDef('plant', 'Plant', required: true, strong: true),
      FieldDef('company', 'Company', type: FT.select, options: kCompanies, required: true),
      FieldDef('location', 'Location', required: true),
      FieldDef('workCenters', 'Work Centers', type: FT.number, min: 0),
      FieldDef('status', 'Status', type: FT.badge, options: ['Active', 'Inactive']),
    ],
  ),
});

// ── computed helpers used by the definitions above ──────────────────────
double _accuracyOf(Rec r) {
  final a = dblOf(r['actualQty']);
  if (a == 0) return 0;
  final v = 100 - ((dblOf(r['forecastQty']) - a).abs() / a * 100);
  return v < 0 ? 0 : double.parse(v.toStringAsFixed(1));
}

int _atpOf(Rec r) => numOf(r['onHand']) + numOf(r['receipts']) + numOf(r['mpsSupply']) - numOf(r['committed']);

double _utilOf(Rec r) {
  final avail = dblOf(r['availableHrsWeek']);
  if (avail <= 0) return 0;
  return double.parse((dblOf(r['plannedHrsWeek']) / avail * 100).toStringAsFixed(0));
}

String _stockStatus(Rec r) {
  final onHand = numOf(r['onHand']);
  if (onHand < numOf(r['safetyStock'])) return 'Critical';
  if (onHand < numOf(r['reorderPoint'])) return 'Reorder';
  if (onHand > numOf(r['maxQty'])) return 'Excess';
  return 'Healthy';
}
