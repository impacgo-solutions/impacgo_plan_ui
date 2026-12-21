import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/plan_providers.dart';
import '../tabs/wms_tab_scaffold.dart';

class PlanTabSpec {
  final String label;

  /// Builds the tab body. [openCode] is set when another screen asked to
  /// open a specific record in this tab.
  final Widget Function(String? openCode) builder;
  final int badge;
  const PlanTabSpec(this.label, this.builder, {this.badge = 0});
}

/// HRMS WmsTabScaffold for one planning screen, plus the cross-screen
/// "open this tab / this record" requests (global search, notifications,
/// approvals inbox, dashboard shortcuts).
class PlanTabs extends ConsumerStatefulWidget {
  final String viewId;
  final List<PlanTabSpec> specs;
  const PlanTabs({super.key, required this.viewId, required this.specs});

  @override
  ConsumerState<PlanTabs> createState() => _PlanTabsState();
}

class _PlanTabsState extends ConsumerState<PlanTabs> {
  final _ctl = WmsTabController(0);
  String? _openCode;
  int? _openTab;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _consume(ref.read(navIntentProvider)));
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _consume(NavIntent? i) {
    if (!mounted || i == null || i.view != widget.viewId) return;
    final idx = i.tab == null ? -1 : widget.specs.indexWhere((s) => s.label == i.tab);
    setState(() {
      if (idx >= 0) {
        _ctl.jumpTo(idx);
        _openTab = idx;
        _openCode = i.code;
      }
    });
    ref.read(navIntentProvider.notifier).state = null;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<NavIntent?>(navIntentProvider, (_, n) => _consume(n));
    return ListenableBuilder(
      listenable: _ctl,
      builder: (context, _) {
        if (_openTab != null && _openTab != _ctl.index) {
          _openTab = null;
          _openCode = null;
        }
        return WmsTabScaffold(
          controller: _ctl,
          tabLabels: [for (final s in widget.specs) s.label],
          badges: {for (final s in widget.specs) if (s.badge > 0) s.label: s.badge},
          tabViews: [
            for (var i = 0; i < widget.specs.length; i++)
              KeyedSubtree(
                key: ValueKey('${widget.specs[i].label}-${_openTab == i ? _openCode : ''}'),
                child: widget.specs[i].builder(_openTab == i ? _openCode : null),
              ),
          ],
        );
      },
    );
  }
}
