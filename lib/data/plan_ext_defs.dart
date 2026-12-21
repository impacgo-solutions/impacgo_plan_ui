import 'plan_core.dart';
import 'plan_entities.dart';
import 'plan_ext_defs2.dart';
import 'plan_ext_defs3.dart';

// Extension layer: the extra fields on the base entities and every entity
// added for the screens in SCREEN_SPEC.md. Helpers keep each definition short.

bool _tb = true; // new fields show as table columns unless an extension turns this off

FieldDef t(String k, String l, {bool? tb, bool strong = false, String? sub, bool req = false, bool full = false, String? hint}) =>
    FieldDef(k, l, inTable: tb ?? _tb, strong: strong, subKey: sub, required: req, full: full, hint: hint);
FieldDef lt(String k, String l) => FieldDef(k, l, type: FT.longText, inTable: false, full: true);
FieldDef n(String k, String l, {bool? tb, String? unit, bool req = false, num? min = 0}) =>
    FieldDef(k, l, type: FT.number, inTable: tb ?? _tb, unit: unit, required: req, min: min);
FieldDef dc(String k, String l, {bool? tb}) => FieldDef(k, l, type: FT.decimal, inTable: tb ?? _tb, min: 0);
FieldDef m(String k, String l, {bool? tb}) => FieldDef(k, l, type: FT.money, inTable: tb ?? _tb, min: 0);
FieldDef pc(String k, String l, {bool? tb}) => FieldDef(k, l, type: FT.progress, inTable: tb ?? _tb, min: 0, max: 100);
FieldDef dt(String k, String l, {bool? tb, bool req = false}) =>
    FieldDef(k, l, type: FT.date, inTable: tb ?? _tb, required: req);
FieldDef sel(String k, String l, List<String> o, {bool? tb, bool req = false}) =>
    FieldDef(k, l, type: FT.select, options: o, inTable: tb ?? _tb, required: req);
FieldDef bd(String k, String l, List<String> o, {bool? tb}) =>
    FieldDef(k, l, type: FT.badge, options: o, inTable: tb ?? _tb);
FieldDef cmp(String k, String l, Object? Function(Rec) f, {FT type = FT.number, bool? tb}) =>
    FieldDef(k, l, type: type, compute: f, inForm: false, inTable: tb ?? _tb);

/// Item picker (select) plus the derived name column, as the base entities do.
List<FieldDef> itemPair({String key = 'item', String? type, bool req = true}) => [
      FieldDef(key, 'Item', type: FT.select, options: itemCodes(type), required: req, inTable: false, optionLabel: itemLabel),
      FieldDef('name', 'Item', inForm: false, strong: true, subKey: key),
    ];

void deriveItem(Rec r) {
  final code = r['item'] as String?;
  if (code != null) r['name'] = itemName(code);
}

EntityDef ent(
  String id,
  String singular,
  String plural,
  String module,
  String prefix,
  List<FieldDef> fields, {
  String idLabel = 'ID',
  List<String> filters = const [],
  bool add = true,
  bool edit = true,
  bool del = true,
  String? empty,
  String nameKey = 'name',
  Rec Function()? defaults,
  void Function(Rec r)? beforeSave,
  List<ActionDef> actions = const [],
  String Function(Rec r)? subtitle,
}) =>
    EntityDef(
      id: id,
      singular: singular,
      plural: plural,
      module: module,
      prefix: prefix,
      fields: [FieldDef('code', idLabel, inForm: false), ...fields],
      filters: filters,
      canAdd: add,
      canEdit: edit,
      canDelete: del,
      emptyMessage: empty ?? 'No ${plural.toLowerCase()} match your search or filters.',
      defaults: defaults,
      beforeSave: beforeSave,
      actions: actions,
      title: (r) => r[nameKey] != null && '${r[nameKey]}'.isNotEmpty ? '${r['code']} — ${r[nameKey]}' : '${r['code']}',
      subtitle: subtitle ?? (_) => singular,
    );

const _owners = kOwners;
const _plants = kPlants;

/// Fields appended to the base entities (hidden from the table so it stays
/// readable; they show in the form and the record detail).
Map<String, List<FieldDef>> buildExtraFields() {
  _tb = false;
  final out = <String, List<FieldDef>>{
    'signals': [
      t('uom', 'UoM'),
      sel('confirmFlag', 'Confirmed / Tentative', ['Confirmed', 'Tentative']),
      t('soLine', 'Sales Order Line No.'),
      sel('plant', 'Plant', _plants),
      sel('createdBy', 'Created By', _owners),
    ],
    'models': [
      t('params', 'Parameters', full: true, hint: 'e.g. window 3 months, alpha 0.4'),
      dt('lastTrained', 'Last Trained'),
      n('itemsCovered', 'Items Covered'),
      t('horizon', 'Horizon'),
    ],
    'forecasts': [
      n('overrideQty', 'Override Qty'),
      t('overrideReason', 'Override Reason', full: true),
      sel('approvedBy', 'Approved By', _owners),
      dt('approvedAt', 'Approved At'),
      t('location', 'Plant / Store'),
      t('version', 'Version'),
    ],
    'seasonal': [
      t('monthlyIndices', 'Monthly Indices (Jan–Dec)', full: true, hint: '12 values, comma separated'),
      t('appliesTo', 'Applies To', hint: 'Item or item group'),
    ],
    'accuracy': [
      pc('mape', 'MAPE'),
      dc('trackingSignal', 'Tracking Signal'),
      t('modelUsed', 'Model Used'),
    ],
    'mrpRuns': [
      sel('plant', 'Plant', _plants),
      t('demandSet', 'Demand Source Set'),
      t('duration', 'Duration'),
      lt('paramSnapshot', 'Parameter Snapshot'),
      lt('errorLog', 'Error Log'),
    ],
    'shortages': [
      t('peggedTo', 'Pegged To', hint: 'Sales order, work order or plan'),
      sel('prefSupplier', 'Preferred Supplier', kVendors),
      n('leadTime', 'Lead Time (days)'),
      sel('action', 'Action', ['Purchase Requisition', 'Transfer', 'Expedite', 'Work Order']),
    ],
    'suggPurchase': [
      dt('orderBy', 'Order-by Date'),
      t('uom', 'UoM'),
      sel('lotRule', 'Lot-size Rule', ['Lot-for-lot', 'Fixed order qty', 'Multiple of', 'Min / Max']),
      n('moq', 'MOQ'),
      sel('rateSource', 'Rate Source', ['Last PO', 'Supplier quote', 'Item master']),
      t('prNumber', 'PR Number'),
    ],
    'suggMfg': [
      t('bomVersion', 'BOM Version'),
      t('routing', 'Routing'),
      dt('startDate', 'Start Date'),
      sel('componentAvail', 'Component Availability', ['Available', 'Partial', 'Short']),
    ],
    'suggTransfer': [
      t('transferNo', 'Transfer No. (Chain)'),
      n('inTransitQty', 'In-transit Qty'),
    ],
    'mps': [
      n('projectedOnHand', 'Projected On-hand'),
      n('safetyStock', 'Safety Stock'),
      sel('firmFlag', 'Firm / Planned', ['Firm', 'Planned']),
      t('makePlanNo', 'Make Plan No.'),
      sel('plant', 'Plant', _plants),
    ],
    'atp': [
      n('cumulativeAtp', 'Cumulative ATP', min: null),
      dt('promiseDate', 'Promise Date'),
    ],
    'workCenters': [
      pc('efficiency', 'Efficiency'),
      n('machineCount', 'Machines'),
      t('calendar', 'Calendar'),
      n('setupTime', 'Setup Time', unit: 'min'),
      m('costRate', 'Cost Rate / hr'),
    ],
    'machines': [
      dt('maintenanceDue', 'Maintenance Due'),
      n('downtimeHrs', 'Downtime Hrs (30 days)'),
      pc('oee', 'OEE'),
    ],
    'resources': [
      sel('shift', 'Shift', kShifts),
      t('period', 'Period'),
      t('jobOpeningNo', 'HRMS Job Opening No.'),
    ],
    'shifts': [
      t('startTime', 'Start'),
      t('endTime', 'End'),
      n('breakMin', 'Break (min)'),
      n('overtimeLimit', 'Overtime Limit (hrs/week)'),
    ],
    'invPolicies': [
      sel('lotRule', 'Lot-size Rule', ['Lot-for-lot', 'Fixed order qty', 'Multiple of', 'Min / Max']),
      n('moq', 'MOQ'),
      n('orderMultiple', 'Order Multiple'),
      pc('serviceTarget', 'Service Level Target'),
      n('reviewPeriod', 'Review Period (days)'),
      sel('xyz', 'XYZ Class', ['X', 'Y', 'Z']),
    ],
    'replenish': [
      n('inTransit', 'In Transit'),
      n('reserved', 'Reserved'),
      dt('lastSaleDate', 'Last Sale Date'),
      t('transferNo', 'Transfer No.'),
    ],
    'vendorPlan': [
      m('plannedSpend', 'Planned Spend'),
      n('capacityLimit', 'Capacity Limit (orders / month)'),
      t('preferredFor', 'Preferred For Items', full: true),
    ],
    'openPOs': [
      dt('needBy', 'Need-by Date'),
      t('coverage', 'Covers Shortage'),
      sel('expedite', 'Expedite Flag', ['Yes', 'No']),
      dt('lastFollowUp', 'Last Follow-up'),
    ],
    'schedDaily': [
      t('startTime', 'Start Time'),
      t('endTime', 'End Time'),
      t('operation', 'Operation'),
      t('machine', 'Machine'),
      n('setup', 'Setup (min)'),
      n('operators', 'Operator Count'),
    ],
    'calEvents': [
      dt('endDate', 'End Date'),
      sel('plant', 'Plant', _plants),
      t('affects', 'Affects', hint: 'Work centre or supplier'),
      sel('workingDay', 'Working Day', ['Working', 'Non-working']),
    ],
    'scenarios': [
      t('baseline', 'Baseline Version'),
      m('revenueImpact', 'Revenue Impact'),
      m('inventoryImpact', 'Inventory Impact'),
      sel('adoptedBy', 'Adopted By', _owners),
      dt('adoptedAt', 'Adopted At'),
    ],
    'exceptions': [
      dt('dueDate', 'Due Date'),
      lt('resolutionNote', 'Resolution Note'),
      t('linkedDoc', 'Linked Document'),
      sel('slaBreach', 'SLA Breach', ['Yes', 'No']),
      sel('autoRaised', 'Auto-raised by Rule', ['Yes', 'No']),
    ],
  };
  _tb = true;
  return out;
}

Map<String, EntityDef> buildExtEntities() => {
      ...buildPlanningEntities(),
      ...buildOperationsEntities(),
    };

/// Applies [buildExtraFields] and adds the new entities to [base].
Map<String, EntityDef> withExtensions(Map<String, EntityDef> base) {
  final extra = buildExtraFields();
  final out = <String, EntityDef>{};
  base.forEach((k, v) => out[k] = extra.containsKey(k) ? v.withFields(extra[k]!) : v);
  out.addAll(buildExtEntities());
  return out;
}
