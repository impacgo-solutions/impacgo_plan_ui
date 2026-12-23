import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../data/plan_core.dart';
import '../providers/plan_providers.dart';
import '../widgets/illustration.dart';

/// What a notification is about, from the screen it opens.
enum _Kind {
  approvals('Approvals', Icons.fact_check_outlined, AppColors.blue600),
  integration('Integration', Icons.sync_problem_rounded, AppColors.amber),
  planning('Planning', Icons.notifications_none_rounded, AppColors.cyan);

  final String label;
  final IconData icon;
  final Color color;
  const _Kind(this.label, this.icon, this.color);
}

_Kind _kindOf(Rec n) => switch ('${n['view']}') {
      'approvals' => _Kind.approvals,
      'integration' => _Kind.integration,
      _ => _Kind.planning,
    };

String _groupOf(Rec n) {
  final time = '${n['time']}'.toLowerCase();
  if (time == 'yesterday') return 'Yesterday';
  return time.contains('ago') || time.contains('now') ? 'Today' : 'Earlier';
}

/// Notification panel laid out like the HRMS bell: unread count, filter chips,
/// date groups and cards with mark-as-read and dismiss.
Future<void> showNotificationPanel(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.12),
    builder: (dc) => _Panel(ref: ref),
  );
}

class _Panel extends StatefulWidget {
  final WidgetRef ref;
  const _Panel({required this.ref});

  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState extends State<_Panel> {
  // null = All, 'unread' = Unread, else a _Kind name.
  String? _filter;

  @override
  Widget build(BuildContext context) {
    final store = widget.ref.read(planStoreProvider);
    final size = MediaQuery.sizeOf(context);
    final narrow = size.width < 600;
    return Dialog(
      alignment: Alignment.topRight,
      insetPadding: EdgeInsets.fromLTRB(narrow ? 12 : 16, 56, narrow ? 12 : 16, 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 420, maxHeight: (size.height - 80).clamp(280.0, 640.0)),
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final items = store.notifications;
            final unread = store.unreadNotifications;
            final kinds = [for (final k in _Kind.values) if (items.any((n) => _kindOf(n) == k)) k];
            // A filter whose items are all gone falls back to All.
            final filter = _filter == null || _filter == 'unread' || kinds.any((k) => k.name == _filter) ? _filter : null;
            final shown = items
                .where((n) => filter == null || (filter == 'unread' ? n['read'] != true : _kindOf(n).name == filter))
                .toList();
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(store.markNotificationsRead, store.clearReadNotifications, unread, items.any((n) => n['read'] == true)),
                SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    children: [
                      _chip('All', null, filter),
                      _chip(unread > 0 ? 'Unread ($unread)' : 'Unread', 'unread', filter),
                      for (final k in kinds) _chip(k.label, k.name, filter),
                    ],
                  ),
                ),
                Divider(height: 1, color: AppColors.border),
                Flexible(child: shown.isEmpty ? _empty(filter) : _list(shown)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _header(VoidCallback markAll, VoidCallback clearRead, int unread, bool hasRead) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 8, 2),
      child: LayoutBuilder(builder: (context, c) {
        return Row(children: [
          // Title and count take all the room the buttons leave. A Flexible
          // beside a Spacer would give the title only half of it.
          Expanded(
            child: Row(children: [
              const Flexible(
                child: Text('Notifications',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
              ),
              if (unread > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(color: AppColors.blue600, borderRadius: BorderRadius.circular(10)),
                  child: Text('$unread', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ],
            ]),
          ),
          if (c.maxWidth < 360)
            IconButton(
              tooltip: 'Mark all read',
              onPressed: unread == 0 ? null : markAll,
              icon: Icon(Icons.done_all_rounded, size: 19, color: AppColors.textSoft),
            )
          else
            TextButton(onPressed: unread == 0 ? null : markAll, child: const Text('Mark all read')),
          PopupMenuButton<String>(
            tooltip: 'More',
            icon: Icon(Icons.more_horiz_rounded, size: 20, color: AppColors.textSoft),
            enabled: hasRead,
            onSelected: (_) => clearRead(),
            itemBuilder: (_) => const [PopupMenuItem(value: 'clear', child: Text('Clear read notifications'))],
          ),
          IconButton(
            tooltip: 'Close',
            onPressed: () => Navigator.of(this.context).pop(),
            icon: Icon(Icons.close_rounded, size: 19, color: AppColors.textSoft),
          ),
        ]);
      }),
    );
  }

  Widget _chip(String label, String? value, String? current) {
    final selected = value == current;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _filter = value),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.blue600 : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? AppColors.blue600 : AppColors.border),
          ),
          child: Text(label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.textSoft)),
        ),
      ),
    );
  }

  Widget _empty(String? filter) {
    final unreadFilter = filter == 'unread';
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        IllustrationView(unreadFilter ? HrmsIllustration.success : HrmsIllustration.noNotifications, width: 170),
        const SizedBox(height: 10),
        Text(unreadFilter ? "You're all caught up" : 'No notifications here',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        const SizedBox(height: 4),
        Text(unreadFilter ? 'Nothing unread right now.' : 'New activity will show up here.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: AppColors.textFaint)),
      ]),
    );
  }

  Widget _list(List<Rec> shown) {
    String? lastGroup;
    final children = <Widget>[];
    for (final n in shown) {
      final group = _groupOf(n);
      if (group != lastGroup) {
        lastGroup = group;
        children.add(Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
          child: Text(group.toUpperCase(),
              style: TextStyle(fontSize: 11.5, letterSpacing: 0.6, fontWeight: FontWeight.w700, color: AppColors.textFaint)),
        ));
      }
      children.add(_card(n));
    }
    return ListView(shrinkWrap: true, padding: const EdgeInsets.only(bottom: 8), children: children);
  }

  Widget _card(Rec n) {
    final store = widget.ref.read(planStoreProvider);
    final kind = _kindOf(n);
    final unread = n['read'] != true;
    return InkWell(
      onTap: () {
        store.markRead('${n['id']}');
        Navigator.of(context).pop();
        final view = '${n['view'] ?? ''}';
        if (view.isNotEmpty) goTo(widget.ref, view);
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 2, 10, 2),
        padding: const EdgeInsets.fromLTRB(10, 10, 6, 10),
        decoration: BoxDecoration(color: unread ? AppColors.blue50 : null, borderRadius: BorderRadius.circular(10)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: kind.color.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(10)),
            child: Icon(kind.icon, size: 18, color: kind.color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text('${n['title']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                          color: unread ? AppColors.text : AppColors.textSoft)),
                ),
                if (unread)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(left: 6, right: 4),
                    decoration: const BoxDecoration(color: AppColors.blue600, shape: BoxShape.circle),
                  ),
              ]),
              const SizedBox(height: 2),
              Text('${n['body']}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, height: 1.35, color: AppColors.textFaint)),
              const SizedBox(height: 6),
              Text('${n['time']}', style: TextStyle(fontSize: 11, color: AppColors.textFaint)),
            ]),
          ),
          Column(children: [
            if (unread) _mini('Mark as read', Icons.done_rounded, () => store.markRead('${n['id']}')),
            _mini('Dismiss', Icons.close_rounded, () => store.dismissNotification('${n['id']}')),
          ]),
        ]),
      ),
    );
  }

  Widget _mini(String tooltip, IconData icon, VoidCallback onTap) => IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
        padding: EdgeInsets.zero,
        iconSize: 16,
        icon: Icon(icon, color: AppColors.textFaint),
      );
}
