import 'package:flutter/material.dart';

import '../core/utils/formatters.dart';
import 'plan_core.dart';
import 'plan_entities.dart';
import 'plan_ext_defs.dart';


const _statusDraft = ['Draft', 'Active', 'Inactive'];

ActionDef _mark(String entity, String label, String to, bool Function(Rec) vis, IconData icon, {bool primary = false}) => ActionDef(
      label: label,
      icon: icon,
      primary: primary,
      visible: vis,
      run: (c, r) async {
        final def = entityDefs[entity]!;
        c.store.setStatus(entity, '${r[def.codeKey]}', to, note: '$label by ${c.store.userName}');
        c.toast('${def.titleOf(r)}: $to.');
      },
    );

/// Entities on the planning screens: demand, MRP, MPS, capacity, inventory,
/// procurement, scheduling, S&OP, integration and administration.
Map<String, EntityDef> buildPlanningEntities() => {
      // ── Demand ──────────────────────────────────────────────────────
      'demandNet': ent('demandNet', 'Demand Netting Line', 'Demand Netting', 'Demand Planning', 'DN-', [
        ...itemPair(type: 'Finished Good'),
        t('period', 'Period', req: true),
        n('forecast', 'Forecast'),
        n('confirmed', 'Confirmed Orders'),
        n('consumed', 'Consumed Forecast'),
        cmp('net', 'Net Demand', (r) => numOf(r['confirmed']) + (numOf(r['forecast']) - numOf(r['consumed'])).clamp(0, 1 << 30)),
        sel('rule', 'Consumption Rule', ['Forward 7 days', 'Backward 7 days', 'Both 7 days', 'None']),
        bd('status', 'Status', ['Netted', 'Pending']),
      ], filters: ['rule', 'status'], beforeSave: deriveItem, defaults: () => {'rule': 'Both 7 days', 'status': 'Pending'}),
      'promos': ent('promos', 'Promotion', 'Promotions & Events', 'Demand Planning', 'PM-', [
        t('name', 'Promotion', req: true, strong: true),
        t('target', 'Item / Group', req: true),
        dt('start', 'Start', req: true),
        dt('end', 'End', req: true),
        pc('upliftPct', 'Uplift %'),
        sel('channel', 'Channel', ['Retail', 'Distributor', 'Direct', 'All']),
        bd('status', 'Status', ['Planned', 'Active', 'Completed', 'Cancelled']),
      ], filters: ['channel', 'status'], idLabel: 'Event ID', defaults: () => {'channel': 'Retail', 'status': 'Planned', 'upliftPct': 10}),

      // ── MRP ─────────────────────────────────────────────────────────
      'plannedOrders': ent('plannedOrders', 'Planned Order', 'Planned Orders', 'Material Requirement Planning', 'PL-', [
        sel('type', 'Type', ['Buy', 'Make', 'Move'], req: true),
        ...itemPair(),
        n('qty', 'Qty', req: true),
        dt('start', 'Start', req: true),
        dt('due', 'Due', req: true),
        sel('fence', 'Fence Zone', ['Frozen', 'Slushy', 'Liquid']),
        t('pegging', 'Pegging', tb: false),
        bd('status', 'Status', ['Planned', 'Firmed', 'Released']),
      ], filters: ['type', 'fence', 'status'], idLabel: 'Order ID', beforeSave: deriveItem, defaults: () => {'type': 'Buy', 'fence': 'Liquid', 'status': 'Planned'}, actions: [
        _mark('plannedOrders', 'Firm', 'Firmed', (r) => r['status'] == 'Planned', Icons.lock_outline, primary: true),
      ]),
      'actionMsgs': ent('actionMsgs', 'Action Message', 'Action Messages', 'Material Requirement Planning', 'AM-', [
        ...itemPair(),
        t('document', 'Document', req: true),
        sel('message', 'Message', ['Expedite', 'De-expedite', 'Cancel', 'Reschedule in', 'Reschedule out'], req: true),
        dt('currentDate', 'Current Date'),
        dt('proposedDate', 'Proposed Date'),
        t('reason', 'Reason', tb: false, full: true),
        bd('status', 'Status', ['Open', 'Done', 'Dismissed']),
      ], filters: ['message', 'status'], idLabel: 'Message ID', beforeSave: deriveItem, defaults: () => {'message': 'Expedite', 'status': 'Open'}, actions: [
        _mark('actionMsgs', 'Mark Done', 'Done', (r) => r['status'] == 'Open', Icons.check, primary: true),
      ]),

      // ── MPS ─────────────────────────────────────────────────────────
      'roughCut': ent('roughCut', 'Rough-cut Line', 'Rough-cut Capacity', 'Master Production Scheduling', 'RC-', [
        t('period', 'Period', req: true),
        sel('workCenter', 'Work Centre', kWorkCenters, req: true),
        n('loadHrs', 'MPS Load Hrs'),
        n('availHrs', 'Available Hrs'),
        cmp('variance', 'Variance Hrs', (r) => numOf(r['availHrs']) - numOf(r['loadHrs'])),
        cmp('status', 'Status', (r) {
          final a = dblOf(r['availHrs']);
          final u = a == 0 ? 0 : dblOf(r['loadHrs']) / a * 100;
          return capacityStatus(u.toDouble());
        }, type: FT.badge),
      ], filters: ['workCenter'], idLabel: 'Line ID', defaults: () => {'workCenter': kWorkCenters[0]}),
      'timeFences': ent('timeFences', 'Time Fence', 'Time Fences', 'Master Production Scheduling', 'TF-', [
        t('target', 'Item / Group', req: true, strong: true),
        n('demandFence', 'Demand Fence (days)'),
        n('planningFence', 'Planning Fence (days)'),
        n('frozenHorizon', 'Frozen Horizon (days)'),
        bd('status', 'Status', _statusDraft),
      ], filters: ['status'], idLabel: 'Fence ID', nameKey: 'target', defaults: () => {'demandFence': 7, 'planningFence': 30, 'frozenHorizon': 7, 'status': 'Active'}),

      // ── Capacity ────────────────────────────────────────────────────
      'loadLevel': ent('loadLevel', 'Load-leveling Suggestion', 'Load Leveling', 'Capacity Planning', 'LL-', [
        sel('workCenter', 'Work Centre', kWorkCenters, req: true),
        t('week', 'Week', req: true),
        pc('load', 'Load'),
        t('move', 'Suggested Move', full: true, hint: 'Order, from week, to week'),
        t('effect', 'Effect on Utilisation'),
        bd('status', 'Status', ['Suggested', 'Approved', 'Rejected']),
      ], filters: ['workCenter', 'status'], idLabel: 'Suggestion ID', defaults: () => {'status': 'Suggested', 'workCenter': kWorkCenters[3]}, actions: [
        _mark('loadLevel', 'Apply', 'Approved', (r) => r['status'] == 'Suggested', Icons.check, primary: true),
      ]),
      'maintWindows': ent('maintWindows', 'Maintenance Window', 'Maintenance Windows', 'Capacity Planning', 'MW-', [
        t('machine', 'Machine', req: true, strong: true),
        dt('start', 'Start', req: true),
        dt('end', 'End', req: true),
        sel('type', 'Type', ['Planned', 'Breakdown']),
        n('lostHrs', 'Capacity Lost (hrs)'),
        n('ordersAffected', 'Orders Affected'),
        bd('status', 'Status', ['Scheduled', 'In Progress', 'Completed']),
      ], filters: ['type', 'status'], idLabel: 'Window ID', nameKey: 'machine', defaults: () => {'type': 'Planned', 'status': 'Scheduled'}),

      // ── Inventory ───────────────────────────────────────────────────
      'stockPos': ent('stockPos', 'Stock Position', 'Stock Position', 'Inventory Planning', 'SK-', [
        ...itemPair(),
        sel('warehouse', 'Warehouse', [...kLocations, 'QC Hold (WH-QC)', 'Scrap (WH-SCR)', 'Rejected (WH-REJ)'], req: true),
        n('onHand', 'On Hand'),
        n('reserved', 'Reserved'),
        n('inTransit', 'In Transit'),
        n('quarantine', 'Quarantine'),
        cmp('available', 'Available', (r) => numOf(r['onHand']) - numOf(r['reserved']) - numOf(r['quarantine'])),
      ], filters: ['warehouse'], idLabel: 'Line ID', add: false, edit: false, del: false, beforeSave: deriveItem),
      'excessObs': ent('excessObs', 'Excess / Obsolete Item', 'Excess & Obsolete', 'Inventory Planning', 'EO-', [
        ...itemPair(),
        n('onHand', 'On Hand'),
        n('daysCover', 'Days of Cover'),
        dt('lastMovement', 'Last Movement'),
        m('value', 'Value'),
        sel('action', 'Recommended Action', ['Stop buying', 'Transfer', 'Scrap', 'Hold']),
        bd('status', 'Status', ['Open', 'Done']),
      ], filters: ['action', 'status'], idLabel: 'Line ID', beforeSave: deriveItem, defaults: () => {'action': 'Hold', 'status': 'Open'}),
      'abcxyz': ent('abcxyz', 'Classification', 'ABC / XYZ Classification', 'Inventory Planning', 'AX-', [
        ...itemPair(),
        m('annualValue', 'Annual Usage Value'),
        sel('abc', 'ABC', ['A', 'B', 'C']),
        pc('variability', 'Demand Variability'),
        sel('xyz', 'XYZ', ['X', 'Y', 'Z']),
        t('recPolicy', 'Recommended Policy'),
      ], filters: ['abc', 'xyz'], idLabel: 'Line ID', beforeSave: deriveItem, defaults: () => {'abc': 'B', 'xyz': 'Y'}),

      // ── Procurement ─────────────────────────────────────────────────
      'purchReqs': ent('purchReqs', 'Purchase Requisition', 'Purchase Requisitions', 'Procurement Planning', 'PRQ-', [
        ...itemPair(),
        n('qty', 'Qty', req: true),
        dt('requiredBy', 'Required By'),
        sel('vendor', 'Vendor', kVendors),
        t('planSource', 'Plan Source'),
        bd('chainStatus', 'Chain Status', ['Draft', 'Approved', 'Converted', 'Rejected']),
        t('poNo', 'PO No.'),
      ], filters: ['vendor', 'chainStatus'], idLabel: 'PR No.', beforeSave: deriveItem, defaults: () => {'chainStatus': 'Draft'}),
      'expedite': ent('expedite', 'Expedite Item', 'Expedite Board', 'Procurement Planning', 'EX-', [
        t('po', 'PO No.', req: true, strong: true),
        t('itemName', 'Item'),
        dt('promised', 'Promised'),
        dt('neededBy', 'Needed By'),
        cmp('gap', 'Gap (days)', (r) {
          final p = parseAnyDate(r['promised']);
          final d = parseAnyDate(r['neededBy']);
          return p == null || d == null ? 0 : p.difference(d).inDays.clamp(0, 999);
        }),
        sel('action', 'Action', ['Call vendor', 'Re-date', 'Alternate source']),
        sel('owner', 'Owner', kOwners),
        bd('status', 'Status', ['Open', 'In Progress', 'Done']),
      ], filters: ['action', 'status'], idLabel: 'Line ID', nameKey: 'po', defaults: () => {'action': 'Call vendor', 'status': 'Open'}),
      'sourcing': ent('sourcing', 'Sourcing Line', 'Sourcing', 'Procurement Planning', 'SR-', [
        ...itemPair(type: 'Raw Material'),
        sel('supplier', 'Supplier', kVendors, req: true),
        n('priority', 'Priority'),
        n('leadTime', 'Lead Time (days)'),
        m('rate', 'Rate'),
        n('moq', 'MOQ'),
        pc('splitPct', 'Split %'),
      ], filters: ['supplier'], idLabel: 'Line ID', beforeSave: deriveItem, defaults: () => {'priority': 1, 'splitPct': 100}),

      // ── Scheduling ──────────────────────────────────────────────────
      'unscheduled': ent('unscheduled', 'Unscheduled Order', 'Unscheduled Orders', 'Production Scheduling', 'US-', [
        t('workOrder', 'Work Order', req: true, strong: true),
        ...itemPair(),
        n('qty', 'Qty'),
        dt('due', 'Due'),
        sel('priority', 'Priority', ['High', 'Medium', 'Low']),
        t('reason', 'Reason Not Scheduled', full: true),
        bd('status', 'Status', ['Open', 'Scheduled']),
      ], filters: ['priority', 'status'], idLabel: 'Line ID', nameKey: 'workOrder', defaults: () => {'priority': 'Medium', 'status': 'Open'}),

      // ── S&OP ────────────────────────────────────────────────────────
      'gapAnalysis': ent('gapAnalysis', 'Gap Line', 'Gap Analysis', 'S&OP Scenarios', 'GA-', [
        t('family', 'Product Family', req: true, strong: true),
        t('month', 'Month', req: true),
        n('demandPlan', 'Demand Plan'),
        n('supplyPlan', 'Supply Plan'),
        cmp('gap', 'Gap', (r) => numOf(r['supplyPlan']) - numOf(r['demandPlan'])),
        t('resolution', 'Proposed Resolution', tb: false, full: true),
        bd('status', 'Status', ['Open', 'In Progress', 'Done']),
      ], filters: ['status'], idLabel: 'Line ID', nameKey: 'family', defaults: () => {'status': 'Open'}),
      'meetingPack': ent('meetingPack', 'Meeting Item', 'Meeting Pack', 'S&OP Scenarios', 'MP-', [
        sel('section', 'Section', ['Agenda', 'Decision', 'Action', 'Attendee'], req: true),
        t('topic', 'Topic', req: true, strong: true),
        sel('owner', 'Owner', kOwners),
        dt('due', 'Due'),
        t('notes', 'Notes', tb: false, full: true),
        bd('status', 'Status', ['Open', 'In Progress', 'Done']),
      ], filters: ['section', 'status'], idLabel: 'Item ID', nameKey: 'topic', defaults: () => {'section': 'Agenda', 'status': 'Open'}),

      // ── Integration ─────────────────────────────────────────────────
      'connections': ent('connections', 'Connection', 'Connections', 'Integration Hub', 'CN-', [
        sel('system', 'System', ['Make', 'Chain', 'Retail', 'HRMS', 'Finance'], req: true),
        t('baseUrl', 'Base URL', req: true),
        t('authType', 'Auth Type'),
        bd('keyStatus', 'Key Status', ['Active', 'Expiring', 'Missing']),
        t('tenant', 'Tenant'),
        t('lastSuccess', 'Last Success'),
        t('rateLimit', 'Rate Limit', tb: false),
        bd('status', 'Status', ['Connected', 'Failed', 'Not tested']),
      ], filters: ['system', 'status'], idLabel: 'Connection ID', nameKey: 'system', defaults: () => {'system': 'Make', 'status': 'Not tested', 'keyStatus': 'Active'}, actions: [
        ActionDef(
          label: 'Test Connection',
          icon: Icons.bolt_outlined,
          visible: (r) => true,
          run: (c, r) async {
            c.store.setStatus('connections', '${r['code']}', 'Connected', note: 'Connection test passed (simulated)');
            c.toast('${r['system']}: connection test passed (simulated; Plan has no backend yet).');
          },
        ),
      ]),
      'syncJobs': ent('syncJobs', 'Sync Job', 'Sync Jobs', 'Integration Hub', 'SJ-', [
        t('job', 'Job', req: true, strong: true),
        t('schedule', 'Schedule'),
        t('lastRun', 'Last Run'),
        n('records', 'Records Read'),
        t('cursor', 'Cursor / Since', tb: false),
        t('nextRun', 'Next Run'),
        bd('status', 'Status', ['Success', 'Running', 'Failed', 'Paused']),
      ], filters: ['status'], idLabel: 'Job ID', nameKey: 'job', defaults: () => {'status': 'Paused'}),

      // ── Reports ─────────────────────────────────────────────────────
      'savedReports': ent('savedReports', 'Saved Report', 'Saved Reports', 'Reports & Analytics', 'SR-', [
        t('name', 'Report Name', req: true, strong: true),
        sel('report', 'Report', ['Forecast accuracy', 'Work-centre utilisation', 'Demand by source', 'Inventory health', 'Planned orders', 'Integration delivery', 'Vendor on-time delivery', 'Service level', 'Plan vs actual', 'Schedule adherence', 'Stock turns', 'Cost outlook'], req: true),
        sel('schedule', 'Schedule', ['None', 'Daily', 'Weekly', 'Monthly']),
        sel('format', 'Format', ['CSV', 'PDF']),
        sel('recipients', 'Email To', [...kOwners, 'Planners']),
        bd('status', 'Status', _statusDraft),
      ], filters: ['schedule', 'status'], idLabel: 'Report ID', defaults: () => {'schedule': 'Weekly', 'format': 'CSV', 'status': 'Active'}),

      // ── Administration ──────────────────────────────────────────────
      'notifRules': ent('notifRules', 'Notification Rule', 'Notification Rules', 'Administration', 'NR-', [
        t('trigger', 'Trigger', req: true, strong: true),
        sel('channel', 'Channel', ['In-app', 'Email', 'In-app + Email']),
        sel('recipients', 'Recipients', [...kOwners, 'Planners', 'Approvers']),
        t('threshold', 'Threshold'),
        bd('status', 'Status', _statusDraft),
      ], filters: ['channel', 'status'], idLabel: 'Rule ID', nameKey: 'trigger', defaults: () => {'channel': 'In-app', 'status': 'Active'}),
    };
