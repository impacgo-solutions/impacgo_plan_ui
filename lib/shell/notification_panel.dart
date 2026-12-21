import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/breakpoints.dart';
import '../providers/plan_providers.dart';

/// Notification panel (HRMS bell): a dialog anchored top-right on desktop,
/// near full-width on phones. Click an item to mark it read and open the
/// screen it is about.
Future<void> showNotificationPanel(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.2),
    builder: (dc) => _Panel(ref: ref),
  );
}

class _Panel extends StatelessWidget {
  final WidgetRef ref;
  const _Panel({required this.ref});

  @override
  Widget build(BuildContext context) {
    final store = ref.read(planStoreProvider);
    final phone = context.isPhone;
    return Dialog(
      alignment: phone ? Alignment.topCenter : Alignment.topRight,
      insetPadding: EdgeInsets.fromLTRB(phone ? 10 : 24, 64, phone ? 10 : 24, 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 420, maxHeight: MediaQuery.sizeOf(context).height - 100),
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final items = store.notifications;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 8, 8),
                  child: Row(children: [
                    const Expanded(child: Text('Notifications', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
                    if (store.unreadNotifications > 0)
                      TextButton(onPressed: store.markNotificationsRead, child: const Text('Mark all read')),
                    IconButton(tooltip: 'Close', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close)),
                  ]),
                ),
                const Divider(height: 1),
                Flexible(
                  child: items.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text("You're all caught up.", textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSoft)),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: items.length,
                          separatorBuilder: (_, _) => Divider(height: 1, color: AppColors.border),
                          itemBuilder: (c, i) {
                            final n = items[i];
                            final unread = n['read'] != true;
                            return InkWell(
                              onTap: () {
                                store.markRead('${n['id']}');
                                Navigator.of(context).pop();
                                final v = '${n['view'] ?? ''}';
                                if (v.isNotEmpty) goTo(ref, v);
                              },
                              child: Container(
                                color: unread ? AppColors.blue50 : null,
                                padding: const EdgeInsets.fromLTRB(18, 12, 6, 12),
                                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 5),
                                    child: Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(color: unread ? AppColors.blue600 : Colors.transparent, shape: BoxShape.circle),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Text('${n['title']}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                                      const SizedBox(height: 2),
                                      Text('${n['body']}', style: TextStyle(fontSize: 12.5, color: AppColors.textSoft, height: 1.35)),
                                      const SizedBox(height: 4),
                                      Text('${n['time']}', style: TextStyle(fontSize: 11.5, color: AppColors.textFaint)),
                                    ]),
                                  ),
                                  IconButton(
                                    tooltip: 'Dismiss',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => store.dismissNotification('${n['id']}'),
                                    icon: Icon(Icons.close, size: 16, color: AppColors.textFaint),
                                  ),
                                ]),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
