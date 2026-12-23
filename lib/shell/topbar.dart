import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/breakpoints.dart';
import '../providers/plan_providers.dart';
import '../providers/theme_notifier.dart';
import 'global_search.dart';
import 'notification_panel.dart';
import 'portal_back_button.dart';
import 'plan_nav.dart';
import 'sidebar.dart' show confirmAndLogout, confirmAndLogoutAllDevices, showMyProfile, showScopeDialog;

double _btn(BuildContext c) => c.isPhone ? 34 : 36;

/// Top bar: global search, theme toggle, approvals, notification bell and the
/// account menu. Below 1000 px it shows a menu button + the module title.
class PlanTopBar extends ConsumerWidget implements PreferredSizeWidget {
  final bool showMenuButton;
  const PlanTopBar({super.key, this.showMenuButton = false});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(planStoreProvider);
    ref.watch(themeProvider);
    final isDark = ref.watch(themeProvider);
    final pending = store.pendingApprovals().length;
    final unread = store.unreadNotifications;

    void go(String id) {
      ref.read(currentViewProvider.notifier).state = id;
      ref.read(recordPageProvider.notifier).state = null;
      Scaffold.maybeOf(context)?.closeDrawer();
    }

    final gap = SizedBox(width: context.isPhone ? 4 : 10);

    return Container(
      height: 64,
      padding: EdgeInsets.symmetric(horizontal: showMenuButton ? 8 : 20),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          PortalBackButton(compact: showMenuButton),
          const SizedBox(width: 10),
          if (showMenuButton)
            Builder(
              builder: (c) => IconButton(
                tooltip: 'Open menu',
                icon: const Icon(Icons.menu),
                onPressed: () => Scaffold.of(c).openDrawer(),
              ),
            ),
          if (!showMenuButton) ...[
            // Fills the bar up to the buttons, as the live HRMS does.
            const Expanded(child: GlobalSearchBar(shortcut: true)),
            const SizedBox(width: 14),
          ] else ...[
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                navLabel(ref.watch(currentViewProvider)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text),
              ),
            ),
            _IconBtn(
              icon: Icons.search,
              tooltip: 'Search',
              onTap: () => showDialog<void>(
                context: context,
                barrierColor: Colors.black.withValues(alpha: 0.35),
                builder: (dc) => Dialog(
                  alignment: Alignment.topCenter,
                  insetPadding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: GlobalSearchBar(autofocus: true, onOpened: () => Navigator.of(dc).pop()),
                  ),
                ),
              ),
            ),
            gap,
          ],
          _IconBtn(
            icon: isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
            onTap: () => ref.read(themeProvider.notifier).toggle(),
          ),
          gap,
          _IconBtn(
            icon: Icons.fact_check_outlined,
            tooltip: 'Approvals',
            count: pending > 0 ? pending : null,
            onTap: () => go('approvals'),
          ),
          gap,
          _IconBtn(
            icon: Icons.notifications_none_rounded,
            tooltip: 'Notifications',
            count: unread > 0 ? unread : null,
            onTap: () => showNotificationPanel(context, ref),
          ),
          SizedBox(width: showMenuButton ? 2 : 10),
          if (showMenuButton)
            Tooltip(
              message: 'Account',
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => showModalBottomSheet<void>(
                  context: context,
                  useSafeArea: true,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  builder: (_) => _AccountSheet(outer: context),
                ),
                child: Padding(padding: const EdgeInsets.all(6), child: _Avatar(store.userName, 15)),
              ),
            )
          else
            PopupMenuButton<String>(
              tooltip: 'Account',
              position: PopupMenuPosition.under,
              offset: const Offset(0, 6),
              onSelected: (v) {
                if (v == 'logout') confirmAndLogout(context, ref);
                if (v == 'scope') showScopeDialog(context, ref);
                if (v == 'profile') showMyProfile(context, ref);
                if (v == 'logoutAll') confirmAndLogoutAllDevices(context, ref);
                if (v == 'settings') go('settings');
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'profile',
                  height: 40,
                  child: Row(children: [Icon(Icons.person_outline_rounded, size: 18), SizedBox(width: 10), Flexible(child: Text('My Profile', overflow: TextOverflow.ellipsis))]),
                ),
                const PopupMenuItem(
                  value: 'scope',
                  height: 40,
                  child: Row(children: [Icon(Icons.swap_horiz_rounded, size: 18), SizedBox(width: 10), Flexible(child: Text('Switch company / plant', overflow: TextOverflow.ellipsis))]),
                ),
                const PopupMenuItem(
                  value: 'settings',
                  height: 40,
                  child: Row(children: [Icon(Icons.tune_rounded, size: 18), SizedBox(width: 10), Flexible(child: Text('Planning settings', overflow: TextOverflow.ellipsis))]),
                ),
                const PopupMenuDivider(height: 8),
                PopupMenuItem(
                  value: 'logout',
                  height: 40,
                  child: Row(children: [
                    Icon(Icons.logout_rounded, size: 18, color: AppColors.red),
                    const SizedBox(width: 10),
                    Text('Log Out', style: TextStyle(color: AppColors.red)),
                  ]),
                ),
                const PopupMenuItem(
                  value: 'logoutAll',
                  height: 40,
                  child: Row(children: [Icon(Icons.devices_other_rounded, size: 18), SizedBox(width: 10), Flexible(child: Text('Log out of all devices', overflow: TextOverflow.ellipsis))]),
                ),
              ],
              child: Container(
                padding: const EdgeInsets.fromLTRB(4, 4, 6, 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Avatar(store.userName, 15),
                    const SizedBox(width: 9),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 170),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(store.userName,
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1),
                          Text(store.userRole,
                              style: TextStyle(fontSize: 11, color: AppColors.textFaint), overflow: TextOverflow.ellipsis, maxLines: 1),
                        ],
                      ),
                    ),
                    Icon(Icons.keyboard_arrow_down, size: 18, color: AppColors.textSoft),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String name;
  final double radius;
  const _Avatar(this.name, this.radius);

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.indigo,
        child: Text(initialsOf(name),
            style: TextStyle(color: Colors.white, fontSize: radius * 0.72, fontWeight: FontWeight.w700)),
      );
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final int? count;
  const _IconBtn({required this.icon, required this.tooltip, required this.onTap, this.count});

  @override
  Widget build(BuildContext context) {
    final badge = count == null ? null : (count! > 99 ? '99+' : '$count');
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          width: _btn(context),
          height: _btn(context),
          decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(10)),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Center(child: Icon(icon, size: 18, color: AppColors.textSoft)),
              if (badge != null)
                Positioned(
                  top: -4,
                  right: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(8)),
                    child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700, height: 1.2)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Phone / tablet account sheet (HRMS _AccountSheet).
class _AccountSheet extends ConsumerWidget {
  final BuildContext outer;
  const _AccountSheet({required this.outer});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(planStoreProvider);
    final isDark = ref.watch(themeProvider);
    void then(VoidCallback a) {
      Navigator.of(context).pop();
      a();
    }

    Widget tile(IconData icon, String label, VoidCallback? onTap, {Widget? trailing, int count = 0}) => InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: trailing == null ? 14 : 6),
            child: Row(children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: AppColors.blue50, borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, size: 17, color: AppColors.blue600),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: AppColors.text))),
              if (count > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(10)),
                  child: Text('$count', style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 6),
              ],
              trailing ?? Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textFaint),
            ]),
          ),
        );

    Widget group(List<Widget> c) => Container(
          decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(14)),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            for (var i = 0; i < c.length; i++) ...[
              if (i > 0) Divider(height: 1, indent: 52, color: AppColors.border),
              c[i],
            ]
          ]),
        );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 16),
              Row(children: [
                _Avatar(store.userName, 26),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(store.userName,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: AppColors.text)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: AppColors.blue50, borderRadius: BorderRadius.circular(8)),
                      child: Text(store.userRole,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.blue600)),
                    ),
                  ]),
                ),
              ]),
              const SizedBox(height: 18),
              group([
                tile(Icons.person_outline_rounded, 'My Profile', () => then(() => showMyProfile(outer, ref))),
                tile(Icons.swap_horiz_rounded, '${store.company} · ${store.plant}', () => then(() => showScopeDialog(outer, ref))),
                tile(Icons.fact_check_outlined, 'Approvals', () => then(() => goTo(ref, 'approvals')), count: store.pendingApprovals().length),
                tile(Icons.notifications_none_rounded, 'Notifications', () => then(() => showNotificationPanel(outer, ref)), count: store.unreadNotifications),
              ]),
              const SizedBox(height: 12),
              group([
                tile(isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined, 'Dark mode', () => ref.read(themeProvider.notifier).toggle(),
                    trailing: Switch(value: isDark, onChanged: (_) => ref.read(themeProvider.notifier).toggle())),
              ]),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.red,
                  side: BorderSide(color: AppColors.red.withValues(alpha: 0.45)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => then(() => confirmAndLogout(outer, ref)),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Log Out', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: () => then(() => confirmAndLogoutAllDevices(outer, ref)),
                icon: const Icon(Icons.devices_other_rounded, size: 18),
                label: const Text('Log out of all devices'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
