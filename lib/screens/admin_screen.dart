import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/plan_providers.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/plan/plan_tabs.dart';
import 'admin_roles.dart';

/// Administration: roles & permissions, users, approval workflows,
/// companies, plants and the audit log.
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    return PlanPage(
      title: 'Administration',
      subtitle: 'Who can do what, who approves what, which companies and plants exist, and a full audit trail.',
      children: [
        PlanTabs(viewId: 'admin', specs: [
          PlanTabSpec('Roles & Permissions', (_) => RolesTab(store: s)),
          entityTabSpec(s, 'users', 'Users'),
          entityTabSpec(s, 'workflows', 'Workflows'),
          entityTabSpec(s, 'companies', 'Companies'),
          entityTabSpec(s, 'plants', 'Plants'),
          entityTabSpec(s, 'audit', 'Audit Log', dateKey: 'ts'),
          entityTabSpec(s, 'notifRules', 'Notification Rules'),
        ]),
      ],
    );
  }
}
