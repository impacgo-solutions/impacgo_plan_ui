import 'package:flutter/material.dart';

import '../data/plan_store.dart';

class NavItem {
  final String id;
  final String label;
  final IconData icon;
  const NavItem(this.id, this.label, this.icon);
}

class NavGroup {
  final String? group;
  final List<NavItem> items;
  const NavGroup(this.group, this.items);
}

/// Sidebar structure: Workspace, then the planning modules in the order a
/// planner works through them (Demand -> MRP -> MPS -> Capacity ->
/// Inventory -> Procurement -> Scheduling), then control, insight,
/// integration and administration.
const kNav = <NavGroup>[
  NavGroup(null, [NavItem('workspace', 'Workspace', Icons.grid_view_rounded)]),
  NavGroup('Planning', [
    NavItem('demand', 'Demand Planning', Icons.trending_up_rounded),
    NavItem('mrp', 'MRP', Icons.account_tree_outlined),
    NavItem('mps', 'Master Schedule', Icons.event_note_outlined),
    NavItem('capacity', 'Capacity Planning', Icons.precision_manufacturing_outlined),
    NavItem('inventory', 'Inventory Planning', Icons.inventory_2_outlined),
    NavItem('procurement', 'Procurement Planning', Icons.local_shipping_outlined),
    NavItem('scheduling', 'Scheduling', Icons.view_timeline_outlined),
  ]),
  NavGroup('Control', [
    NavItem('exceptions', 'Exceptions', Icons.warning_amber_rounded),
    NavItem('approvals', 'Approvals', Icons.fact_check_outlined),
    NavItem('tracker', 'Release Tracker', Icons.rocket_launch_outlined),
  ]),
  NavGroup('Integration', [
    NavItem('integration', 'Integration Hub', Icons.hub_outlined),
  ]),
  NavGroup('System', [
    NavItem('settings', 'Planning Settings', Icons.tune_rounded),
    NavItem('admin', 'Administration', Icons.admin_panel_settings_outlined),
  ]),
];

String navLabel(String id) {
  for (final g in kNav) {
    for (final i in g.items) {
      if (i.id == id) return i.label;
    }
  }
  return '';
}

/// Count pill beside a nav item (open work only).
int? navCount(PlanStore s, String id) {
  switch (id) {
    case 'exceptions':
      final n = s.openExceptions;
      return n > 0 ? n : null;
    case 'approvals':
      final n = s.pendingApprovals().length;
      return n > 0 ? n : null;
    case 'mrp':
      final n = s.openShortages;
      return n > 0 ? n : null;
  }
  return null;
}

/// Which screen and tab shows each entity: used by global search,
/// notifications and the approvals inbox to open the exact record.
class EntityRoute {
  final String view;
  final String tab;
  const EntityRoute(this.view, this.tab);
}

const kEntityRoutes = <String, EntityRoute>{
  'signals': EntityRoute('demand', 'Demand Signals'),
  'forecasts': EntityRoute('demand', 'Forecasts'),
  'models': EntityRoute('demand', 'Forecast Models'),
  'seasonal': EntityRoute('demand', 'Seasonality'),
  'accuracy': EntityRoute('demand', 'Forecast Accuracy'),
  'shortages': EntityRoute('mrp', 'Material Shortages'),
  'suggPurchase': EntityRoute('mrp', 'Planned Purchases'),
  'suggMfg': EntityRoute('mrp', 'Planned Production'),
  'suggTransfer': EntityRoute('mrp', 'Planned Transfers'),
  'mrpRuns': EntityRoute('mrp', 'MRP Runs'),
  'mps': EntityRoute('mps', 'Master Schedule'),
  'atp': EntityRoute('mps', 'Available to Promise'),
  'workCenters': EntityRoute('capacity', 'Work Centers'),
  'machines': EntityRoute('capacity', 'Machines'),
  'resources': EntityRoute('capacity', 'Workforce'),
  'shifts': EntityRoute('capacity', 'Shifts'),
  'invPolicies': EntityRoute('inventory', 'Policies'),
  'replenish': EntityRoute('inventory', 'Replenishment'),
  'vendorPlan': EntityRoute('procurement', 'Vendor Plan'),
  'openPOs': EntityRoute('procurement', 'Open POs'),
  'schedDaily': EntityRoute('scheduling', 'Daily'),
  'schedWeekly': EntityRoute('scheduling', 'Weekly'),
  'schedMonthly': EntityRoute('scheduling', 'Monthly'),
  'exceptions': EntityRoute('exceptions', 'Exceptions'),
  'events': EntityRoute('integration', 'Event Monitor'),
  'contracts': EntityRoute('integration', 'Data Contracts'),
  'recon': EntityRoute('integration', 'Reconciliation'),
  'audit': EntityRoute('admin', 'Audit Log'),
  'users': EntityRoute('admin', 'Users'),
  'workflows': EntityRoute('admin', 'Workflows'),
  'companies': EntityRoute('admin', 'Companies'),
  'plants': EntityRoute('admin', 'Plants'),
  'demandNet': EntityRoute('demand', 'Demand Netting'),
  'promos': EntityRoute('demand', 'Promotions & Events'),
  'plannedOrders': EntityRoute('mrp', 'Planned Orders'),
  'actionMsgs': EntityRoute('mrp', 'Action Messages'),
  'roughCut': EntityRoute('mps', 'Rough-cut Capacity'),
  'timeFences': EntityRoute('mps', 'Time Fences'),
  'loadLevel': EntityRoute('capacity', 'Load Leveling'),
  'maintWindows': EntityRoute('capacity', 'Maintenance'),
  'stockPos': EntityRoute('inventory', 'Stock Position'),
  'excessObs': EntityRoute('inventory', 'Excess & Obsolete'),
  'abcxyz': EntityRoute('inventory', 'ABC / XYZ'),
  'purchReqs': EntityRoute('procurement', 'Requisitions'),
  'expedite': EntityRoute('procurement', 'Expedite Board'),
  'sourcing': EntityRoute('procurement', 'Sourcing'),
  'unscheduled': EntityRoute('scheduling', 'Unscheduled'),
  'connections': EntityRoute('integration', 'Connections'),
  'syncJobs': EntityRoute('integration', 'Sync Jobs'),
  'notifRules': EntityRoute('admin', 'Notification Rules'),
  'prodPlans': EntityRoute('tracker', 'Production Plans'),
  'workOrders': EntityRoute('tracker', 'Work Orders'),
  'prDocs': EntityRoute('tracker', 'PRs & POs'),
  'transfers': EntityRoute('tracker', 'Transfers'),
  'releaseQueue': EntityRoute('tracker', 'Release Queue'),
};

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
}
