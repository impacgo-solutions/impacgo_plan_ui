import 'package:flutter/material.dart';

import '../core/utils/formatters.dart';
import 'erp_map.dart';
import 'plan_core.dart';
import 'plan_entities.dart';
import 'plan_ext_defs.dart';

const _statusDraft = ['Draft', 'Active', 'Inactive'];

ActionDef _to(String entity, String label, String to, bool Function(Rec) vis, IconData icon, {String? event, String target = 'Make', String? api}) =>
    ActionDef(
      label: label,
      icon: icon,
      primary: true,
      visible: vis,
      run: (c, r) async {
        final def = entityDefs[entity]!;
        c.store.setStatus(entity, '${r[def.codeKey]}', to,
            note: '$label by ${c.store.userName}', event: event, target: target, api: api);
        c.toast('${def.titleOf(r)}: $to.');
      },
    );

/// Entities on the new screens: workbench, release tracker, master-data
/// readiness, suppliers, job-work, distribution, versions, cost, tasks.
Map<String, EntityDef> buildOperationsEntities() => {
      // ── Planning Workbench ─────────────────────────────────────────
      'pegging': ent('pegging', 'Pegging Line', 'Pegging', 'Planning Workbench', 'PG-', [
        ...itemPair(),
        sel('kind', 'Kind', ['Demand', 'Supply'], req: true),
        sel('sourceType', 'Source Type', ['Sales Order', 'Forecast', 'Work Order', 'Parent BOM', 'Purchase Order', 'Transfer', 'Plan']),
        t('sourceDoc', 'Source Document', req: true),
        n('qty', 'Qty'),
        dt('date', 'Date'),
        bd('status', 'Status', ['Covered', 'Short', 'Open']),
      ], filters: ['item', 'kind', 'status'], idLabel: 'Line ID', beforeSave: deriveItem, defaults: () => {'kind': 'Demand', 'status': 'Open'}),
      'whereUsed': ent('whereUsed', 'BOM Line', 'Where-used / Explosion', 'Planning Workbench', 'WU-', [
        t('parent', 'Parent', strong: true),
        n('level', 'Level'),
        t('component', 'Component', strong: true),
        dc('qtyPer', 'Qty per'),
        pc('scrap', 'Scrap %'),
        n('required', 'Required Qty'),
        n('available', 'Available'),
        cmp('shortage', 'Shortage', (r) => (numOf(r['required']) - numOf(r['available'])).clamp(0, 1 << 30)),
      ], filters: ['parent'], idLabel: 'Line ID', add: false, edit: false, del: false, nameKey: 'component'),

      // ── Release & Execution Tracker ────────────────────────────────
      'prodPlans': ent('prodPlans', 'Production Plan', 'Production Plans', 'Release Tracker', 'PP-', [
        t('planNo', 'Plan No.', strong: true),
        t('mpsSource', 'MPS Source'),
        t('items', 'Items'),
        n('qty', 'Qty'),
        bd('makeStatus', 'Make Status', ['Draft', 'Submitted', 'Approved', 'Released', 'Failed']),
        n('woCreated', 'Work Orders Created'),
        t('releasedBy', 'Released By', tb: false),
        t('releasedAt', 'Released At', tb: false),
        t('error', 'Error', tb: false, full: true),
      ], filters: ['makeStatus'], idLabel: 'ID', add: false, edit: false, del: false, nameKey: 'planNo', actions: [
        ActionDef(
          label: 'Release to Make',
          icon: Icons.rocket_launch_outlined,
          primary: true,
          confirm: 'Make creates the work orders from this approved plan.',
          visible: (r) => r['makeStatus'] == 'Approved',
          run: (c, r) async {
            c.store.setStatus('prodPlans', '${r['code']}', 'Released',
                note: 'Released to Make by ${c.store.userName}',
                event: 'PlannedOrderReleased',
                target: 'Make',
                api: ErpApi.makeReleasePlan,
                patch: {'makeStatus': 'Released', 'releasedBy': c.store.userName, 'releasedAt': dOff(0)});
            c.toast('${r['planNo']} released to Make.');
          },
        ),
      ]),
      'workOrders': ent('workOrders', 'Work Order', 'Work Orders', 'Release Tracker', 'WO-', [
        t('wo', 'WO No.', strong: true),
        ...itemPair().skip(1),
        n('qtyPlanned', 'Qty Planned'),
        n('qtyDone', 'Qty Completed'),
        n('scrap', 'Scrap'),
        dt('start', 'Start'),
        dt('due', 'Due'),
        sel('workCenter', 'Work Centre', kWorkCenters),
        cmp('delay', 'Delay (days)', (r) {
          final d = parseAnyDate(r['due']);
          if (d == null || r['status'] == 'Completed') return 0;
          return today().difference(d).inDays.clamp(0, 999);
        }),
        cmp('pva', 'Plan vs Actual', (r) => numOf(r['qtyPlanned']) == 0 ? 0 : (numOf(r['qtyDone']) / numOf(r['qtyPlanned']) * 100).round(), type: FT.progress),
        bd('status', 'Status', ['Released', 'In Progress', 'Completed', 'Delayed']),
      ], filters: ['workCenter', 'status'], idLabel: 'ID', add: false, edit: false, del: false, nameKey: 'wo'),
      'prDocs': ent('prDocs', 'Procurement Document', 'PRs & POs', 'Release Tracker', 'PD-', [
        sel('docType', 'Type', ['PR', 'PO']),
        t('docNo', 'Document No.', strong: true),
        ...itemPair().skip(1),
        n('qty', 'Qty'),
        sel('vendor', 'Vendor', kVendors),
        bd('approval', 'Approval', ['Draft', 'Pending', 'Approved', 'Rejected']),
        dt('promised', 'Promised'),
        n('received', 'Received'),
        cmp('late', 'Late', (r) {
          final d = parseAnyDate(r['promised']);
          return d != null && d.isBefore(today()) && numOf(r['received']) < numOf(r['qty']) ? 'Late' : 'On Track';
        }, type: FT.badge),
      ], filters: ['docType', 'vendor', 'approval'], idLabel: 'ID', add: false, edit: false, del: false, nameKey: 'docNo'),
      'transfers': ent('transfers', 'Transfer', 'Transfers', 'Release Tracker', 'TRF-', [
        t('trNo', 'TR No.', strong: true),
        ...itemPair().skip(1),
        n('qty', 'Qty'),
        sel('from', 'From', kLocations),
        sel('to', 'To', kLocations),
        bd('status', 'Status', ['Requested', 'Approved', 'Dispatched', 'Received']),
      ], filters: ['from', 'to', 'status'], idLabel: 'ID', add: false, edit: false, del: false, nameKey: 'trNo'),
      'releaseQueue': ent('releaseQueue', 'Release Item', 'Release Queue', 'Release Tracker', 'RQ-', [
        ...itemPair(),
        sel('docType', 'Document Type', ['Production Plan', 'Purchase Requisition', 'Transfer', 'PO Expedite']),
        dt('plannedDate', 'Planned Date'),
        sel('approver', 'Approver', kOwners),
        t('blocker', 'Blocker'),
        bd('status', 'Status', ['Ready', 'Blocked', 'Released']),
      ], filters: ['docType', 'status'], idLabel: 'Queue ID', beforeSave: deriveItem, defaults: () => {'docType': 'Production Plan', 'status': 'Ready'}, actions: [
        _to('releaseQueue', 'Release', 'Released', (r) => r['status'] == 'Ready', Icons.rocket_launch_outlined,
            event: 'PlannedOrderReleased', target: 'Make', api: 'POST /api/mfg/production-plans/{id}/create-work-orders'),
      ]),

      // ── Master Data Readiness ──────────────────────────────────────
      'itemChecks': ent('itemChecks', 'Item Check', 'Item Checks', 'Master Data Readiness', 'RI-', [
        ...itemPair(),
        sel('activeBom', 'Active BOM', ['Yes', 'No', 'n/a']),
        sel('bomStatus', 'BOM Status', ['Active', 'Draft', 'Missing', 'n/a']),
        t('routing', 'Routing'),
        sel('leadTime', 'Lead Time Set', ['Yes', 'No']),
        t('supplier', 'Preferred Supplier'),
        sel('uom', 'Unit of Measure', ['Yes', 'No']),
        sel('safety', 'Safety Stock Policy', ['Yes', 'No']),
        t('blockers', 'Blockers', tb: false, full: true),
        bd('status', 'Status', ['Ready', 'Blocked']),
      ], filters: ['bomStatus', 'status'], idLabel: 'Check ID', add: false, edit: false, del: false),
      'wcChecks': ent('wcChecks', 'Work Centre Check', 'Work Centre Checks', 'Master Data Readiness', 'RW-', [
        sel('workCenter', 'Work Centre', kWorkCenters),
        n('machines', 'Machines'),
        sel('shiftCalendar', 'Shift Calendar', ['Yes', 'No']),
        sel('capacitySet', 'Capacity Set', ['Yes', 'No']),
        sel('costRate', 'Cost Rate', ['Yes', 'No']),
        t('blockers', 'Blockers', tb: false, full: true),
        bd('status', 'Status', ['Ready', 'Blocked']),
      ], filters: ['status'], idLabel: 'Check ID', add: false, edit: false, del: false, nameKey: 'workCenter'),
      'supplierChecks': ent('supplierChecks', 'Supplier Check', 'Supplier Checks', 'Master Data Readiness', 'RS-', [
        sel('supplier', 'Supplier', kVendors),
        sel('leadTime', 'Lead Time', ['Yes', 'No']),
        sel('rate', 'Rate', ['Yes', 'No']),
        sel('active', 'Active', ['Yes', 'No']),
        sel('approved', 'Approved', ['Yes', 'No']),
        t('blockers', 'Blockers', tb: false, full: true),
        bd('status', 'Status', ['Ready', 'Blocked']),
      ], filters: ['status'], idLabel: 'Check ID', add: false, edit: false, del: false, nameKey: 'supplier'),
      'syncStatus': ent('syncStatus', 'Sync Status', 'Sync Status', 'Master Data Readiness', 'RY-', [
        t('entity', 'Entity', strong: true),
        t('source', 'Source'),
        t('lastRead', 'Last Read'),
        n('records', 'Records'),
        n('mismatches', 'Mismatches'),
        t('note', 'Note', tb: false, full: true),
        bd('status', 'Status', ['In Sync', 'Review', 'Failed']),
      ], filters: ['status'], idLabel: 'Sync ID', add: false, edit: false, del: false, nameKey: 'entity'),

      // ── Supplier Planning ──────────────────────────────────────────
      'scorecard': ent('scorecard', 'Supplier Scorecard', 'Scorecard', 'Supplier Planning', 'SS-', [
        sel('vendor', 'Supplier', kVendors, req: true),
        pc('otd', 'On-time Delivery'),
        dc('leadVar', 'Lead-time Variance (days)'),
        pc('rejectPct', 'Quality Rejects'),
        dc('priceVar', 'Price Variance %'),
        dc('rating', 'Rating'),
        cmp('tier', 'Tier', (r) => dblOf(r['otd']) >= 90 ? 'Preferred' : 'Standard', type: FT.badge),
      ], filters: ['vendor'], idLabel: 'Score ID', nameKey: 'vendor', defaults: () => {'otd': 90, 'rating': 4.0}),
      'commitments': ent('commitments', 'Commitment', 'Capacity & Commitments', 'Supplier Planning', 'SM-', [
        sel('vendor', 'Supplier', kVendors, req: true),
        m('plannedSpend', 'Planned Spend'),
        n('orders', 'Orders per Month'),
        n('limit', 'Limit (orders / month)'),
        cmp('util', 'Utilisation', (r) => numOf(r['limit']) == 0 ? 0 : (numOf(r['orders']) / numOf(r['limit']) * 100).round(), type: FT.progress),
        bd('status', 'Status', ['Within Limit', 'Near Limit', 'Over Limit']),
      ], filters: ['vendor', 'status'], idLabel: 'ID', nameKey: 'vendor'),
      'quotes': ent('quotes', 'Quote', 'Quotes', 'Supplier Planning', 'SQ-', [
        t('rfq', 'RFQ No.', strong: true, req: true),
        ...itemPair(type: 'Raw Material'),
        sel('vendor', 'Supplier', kVendors),
        m('rate', 'Rate'),
        n('moq', 'MOQ'),
        dt('validTill', 'Valid Till'),
        bd('status', 'Status', ['Open', 'Accepted', 'Expired']),
      ], filters: ['vendor', 'status'], idLabel: 'Quote ID', nameKey: 'rfq', beforeSave: deriveItem, defaults: () => {'status': 'Open'}),
      'supplierTrend': ent('supplierTrend', 'Trend Point', 'Performance Trend', 'Supplier Planning', 'PT-', [
        sel('vendor', 'Supplier', kVendors),
        t('month', 'Month'),
        pc('otd', 'On-time Delivery'),
        n('leadActual', 'Actual Lead Time (days)'),
        n('orders', 'Orders'),
      ], filters: ['vendor'], idLabel: 'ID', add: false, edit: false, del: false, nameKey: 'vendor'),

      // ── Job-work ───────────────────────────────────────────────────
      'jobOps': ent('jobOps', 'Outsourced Operation', 'Outsourced Operations', 'Job-work Planning', 'JO-', [
        t('operation', 'Operation', req: true, strong: true),
        ...itemPair().skip(1),
        sel('worker', 'Job Worker', ['Shakti Galvanizers', 'Coatwell Powder Coaters'], req: true),
        n('sent', 'Qty Sent'),
        n('returned', 'Qty Returned'),
        dt('due', 'Due'),
        m('rate', 'Rate'),
        bd('status', 'Status', ['Planned', 'Sent', 'Partially Received', 'Received']),
      ], filters: ['worker', 'status'], idLabel: 'Job ID', nameKey: 'operation', defaults: () => {'worker': 'Shakti Galvanizers', 'status': 'Planned'}),
      'jobMaterial': ent('jobMaterial', 'Material at Job Worker', 'Material at Job Worker', 'Job-work Planning', 'JM-', [
        ...itemPair(),
        sel('worker', 'Job Worker', ['Shakti Galvanizers', 'Coatwell Powder Coaters']),
        n('qty', 'Qty'),
        dt('since', 'Since'),
        cmp('daysOut', 'Days Outstanding', (r) {
          final d = parseAnyDate(r['since']);
          return d == null ? 0 : today().difference(d).inDays.clamp(0, 9999);
        }),
        bd('status', 'Status', ['On Track', 'Delayed']),
      ], filters: ['worker', 'status'], idLabel: 'Line ID', beforeSave: deriveItem),
      'jobCapacity': ent('jobCapacity', 'Job-worker Capacity', 'Job-work Capacity', 'Job-work Planning', 'JC-', [
        sel('worker', 'Job Worker', ['Shakti Galvanizers', 'Coatwell Powder Coaters'], req: true),
        n('weeklyCapacity', 'Weekly Capacity (units)'),
        n('load', 'Load (units)'),
        cmp('loadPct', 'Load %', (r) => numOf(r['weeklyCapacity']) == 0 ? 0 : (numOf(r['load']) / numOf(r['weeklyCapacity']) * 100).round(), type: FT.progress),
        bd('status', 'Status', ['Available', 'Near Capacity', 'Overloaded']),
      ], filters: ['worker', 'status'], idLabel: 'ID', nameKey: 'worker'),

      // ── Distribution Network ───────────────────────────────────────
      'stores': ent('stores', 'Store', 'Stores', 'Distribution Network', 'DS-', [
        sel('store', 'Store', kLocations.sublist(3), req: true),
        n('stock', 'Stock (units)'),
        n('coverDays', 'Cover (days)'),
        n('weeklySales', 'Weekly Sales'),
        t('source', 'Source', tb: false),
        bd('status', 'Status', ['Healthy', 'Low Stock', 'Overstock']),
      ], filters: ['status'], idLabel: 'Store ID', nameKey: 'store', add: false, edit: false, del: false),
      'lanes': ent('lanes', 'Lane', 'Lanes', 'Distribution Network', 'LN-', [
        sel('from', 'From', kLocations, req: true),
        sel('to', 'To', kLocations, req: true),
        n('transitDays', 'Transit (days)'),
        m('cost', 'Cost per Unit'),
        bd('status', 'Status', _statusDraft),
      ], filters: ['from', 'to', 'status'], idLabel: 'Lane ID', nameKey: 'from', defaults: () => {'status': 'Active'}),
      'transferPlan': ent('transferPlan', 'Transfer Plan Line', 'Transfer Plan', 'Distribution Network', 'TP-', [
        ...itemPair(type: 'Finished Good'),
        sel('from', 'From', kLocations),
        sel('to', 'To', kLocations),
        n('qty', 'Qty'),
        dt('date', 'Date'),
        bd('status', 'Status', ['Draft', 'Pending Approval', 'Approved', 'Dispatched']),
      ], filters: ['from', 'to', 'status'], idLabel: 'Plan ID', beforeSave: deriveItem, defaults: () => {'from': kLocations[0], 'status': 'Draft'}),
      'sellThrough': ent('sellThrough', 'Sell-through Line', 'Store Sell-through', 'Distribution Network', 'SL-', [
        ...itemPair(type: 'Finished Good'),
        sel('store', 'Store', kLocations.sublist(3)),
        t('week', 'Week'),
        n('sold', 'Units Sold'),
        n('endStock', 'Closing Stock'),
        pc('sellPct', 'Sell-through %'),
      ], filters: ['store'], idLabel: 'Line ID', add: false, edit: false, del: false),

      // ── Plan Versions ──────────────────────────────────────────────
      'versions': ent('versions', 'Plan Version', 'Versions', 'Plan Versions', 'VR-', [
        t('name', 'Version', req: true, strong: true),
        sel('type', 'Type', ['Baseline', 'Scenario', 'Frozen']),
        sel('createdBy', 'Created By', kOwners),
        sel('frozen', 'Frozen', ['Yes', 'No']),
        t('basis', 'Basis', tb: false),
        n('demand', 'Demand (units)', tb: false),
        n('supply', 'Supply (units)', tb: false),
        pc('capacity', 'Capacity Load', tb: false),
        m('cost', 'Plan Cost', tb: false),
        bd('status', 'Status', ['Draft', 'Active', 'Archived']),
      ], filters: ['type', 'status'], idLabel: 'Version ID', defaults: () => {'type': 'Scenario', 'frozen': 'No', 'status': 'Draft'}, actions: [
        _to('versions', 'Freeze', 'Active', (r) => r['frozen'] == 'No' && r['status'] == 'Draft', Icons.lock_outline, target: 'Plan'),
      ]),
      'rollbackLog': ent('rollbackLog', 'Rollback Entry', 'Rollback Log', 'Plan Versions', 'RB-', [
        t('version', 'Version', strong: true),
        t('action', 'Action'),
        t('by', 'By'),
        t('time', 'Time'),
        t('reason', 'Reason', full: true),
      ], idLabel: 'Log ID', add: false, edit: false, del: false, nameKey: 'version'),

      // ── Cost & Budget Outlook ──────────────────────────────────────
      'costOutlook': ent('costOutlook', 'Cost Line', 'Cost Outlook', 'Cost & Budget Outlook', 'CO-', [
        t('period', 'Period', req: true, strong: true),
        t('costCentre', 'Cost Centre'),
        m('material', 'Material'),
        m('labour', 'Labour'),
        m('overhead', 'Overhead'),
        cmp('total', 'Total', (r) => numOf(r['material']) + numOf(r['labour']) + numOf(r['overhead']), type: FT.money),
      ], filters: ['costCentre'], idLabel: 'Line ID', nameKey: 'period', add: false, edit: false, del: false),
      'budgetVsPlan': ent('budgetVsPlan', 'Budget Line', 'Budget vs Plan', 'Cost & Budget Outlook', 'BV-', [
        t('line', 'Budget Line', strong: true),
        m('budget', 'Budget'),
        m('plan', 'Plan'),
        cmp('variance', 'Variance', (r) => numOf(r['plan']) - numOf(r['budget']), type: FT.money),
        cmp('variancePct', 'Variance %', (r) => numOf(r['budget']) == 0 ? 0 : ((numOf(r['plan']) - numOf(r['budget'])) / numOf(r['budget']) * 100).round(), type: FT.percent),
        bd('status', 'Status', ['On Target', 'Review', 'Critical']),
      ], filters: ['status'], idLabel: 'Line ID', nameKey: 'line', add: false, edit: false, del: false),
      'ledgerLines': ent('ledgerLines', 'Ledger Line', 'Ledger Lines', 'Cost & Budget Outlook', 'LD-', [
        dt('date', 'Date'),
        t('account', 'Account', strong: true),
        t('costCentre', 'Cost Centre'),
        t('description', 'Description', tb: false, full: true),
        m('debit', 'Debit'),
        m('credit', 'Credit'),
      ], filters: ['costCentre'], idLabel: 'Line ID', nameKey: 'account', add: false, edit: false, del: false),

      // ── Notifications & Tasks ──────────────────────────────────────
      'tasks': ent('tasks', 'Task', 'My Tasks', 'Notifications & Tasks', 'TK-', [
        t('task', 'Task', req: true, strong: true),
        t('source', 'Source'),
        dt('due', 'Due'),
        sel('priority', 'Priority', ['High', 'Medium', 'Low']),
        sel('owner', 'Owner', kOwners),
        t('link', 'Linked Record', tb: false),
        bd('status', 'Status', ['Open', 'In Progress', 'Done']),
      ], filters: ['priority', 'status'], idLabel: 'Task ID', nameKey: 'task', defaults: () => {'priority': 'Medium', 'status': 'Open', 'owner': kOwners[0]}, actions: [
        _to('tasks', 'Mark Done', 'Done', (r) => r['status'] != 'Done', Icons.check, target: 'Plan'),
      ]),
      'alertRows': ent('alertRows', 'Alert', 'Alerts', 'Notifications & Tasks', 'AR-', [
        t('rule', 'Rule', strong: true),
        t('message', 'Message', full: true),
        t('time', 'Time'),
        sel('severity', 'Severity', ['Critical', 'High', 'Medium', 'Low']),
        bd('status', 'Status', ['Unread', 'Read']),
      ], filters: ['severity', 'status'], idLabel: 'Alert ID', nameKey: 'rule', add: false, edit: false, actions: [
        _to('alertRows', 'Mark Read', 'Read', (r) => r['status'] == 'Unread', Icons.done_all, target: 'Plan'),
      ]),
      'mentions': ent('mentions', 'Mention', 'Mentions & Comments', 'Notifications & Tasks', 'MN-', [
        t('record', 'Record', strong: true),
        t('by', 'From'),
        t('comment', 'Comment', full: true),
        t('time', 'Time'),
        bd('status', 'Status', ['Unread', 'Read']),
      ], filters: ['status'], idLabel: 'Mention ID', nameKey: 'record', add: false, edit: false),
    };
