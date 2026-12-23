import '../shell/plan_nav.dart';
import 'plan_entities.dart';
import 'plan_store.dart';

/// What the signed-in user's role allows: N = none, V = view, E = edit,
/// A = approve.
extension PlanAccess on PlanStore {
  static const _rank = {'N': 0, 'V': 1, 'E': 2, 'A': 3};

  /// Access level for a nav screen id (see shell/plan_nav.dart).
  String levelFor(String viewId) {
    for (final g in kNav) {
      for (final i in g.items) {
        if (i.id != viewId) continue;
        final col = kRbacCols.indexOf(i.label);
        final row = rbac.where((r) => r['role'] == userRole);
        if (col < 0 || row.isEmpty) return 'N';
        return '${(row.first['vals'] as List)[col]}';
      }
    }
    return 'A';
  }

  bool _atLeast(String viewId, String level) => _rank[levelFor(viewId)]! >= _rank[level]!;

  bool canView(String viewId) => _atLeast(viewId, 'V');
  bool canEdit(String viewId) => _atLeast(viewId, 'E');
  bool canApprove(String viewId) => _atLeast(viewId, 'A');

  /// Records with no screen of their own (to-dos, mentions) are personal.
  bool canEditEntity(String entityId) {
    final route = kEntityRoutes[entityId];
    return route == null || canEdit(route.view);
  }

  bool canApproveEntity(String entityId) {
    final route = kEntityRoutes[entityId];
    return route == null || canApprove(route.view);
  }

  bool canRun(String entityId, bool approval) => approval ? canApproveEntity(entityId) : canEditEntity(entityId);

  String deniedMessage(String entityId) => 'Your role ($userRole) does not allow this change.';
}
