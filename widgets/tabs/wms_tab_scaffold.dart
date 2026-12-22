import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../horizontal_scroll_area.dart';

/// Optional external controller so a page-header button can jump the
/// scaffold to a specific tab (e.g. Leave's "Apply Leave" header button,
/// ported from source's `document.querySelector(...).click()`).
class WmsTabController extends ChangeNotifier {
  int index;
  WmsTabController([this.index = 0]);

  void jumpTo(int i) {
    if (i == index) return;
    index = i;
    notifyListeners();
  }

  // Called by WmsTabScaffold when the user taps a tab, so external listeners
  // (e.g. lazy-load logic on the profile screen) are notified on every select.
  void _selectAndNotify(int i) {
    index = i;
    notifyListeners();
  }
}

/// Ported from app.js `tabbar(tabs, group)` + `.tabpanel{display:none}` /
/// `.tabpanel.active{display:block}`. Deliberately NOT built on Flutter's
/// TabBar/TabBarView: those require a bounded-height viewport (swipeable
/// PageView underneath) and lay out every panel to size the view, which would
/// reserve blank space under short tabs sized to the tallest sibling tab —
/// the source's plain `display:none` toggle has no such cost. A simple active-
/// index switch matches source behavior exactly (instant switch, no swipe
/// animation, natural per-tab height) while still living inside the page's
/// single scroll view.
class WmsTabScaffold extends StatefulWidget {
  final List<String> tabLabels;
  final List<Widget> tabViews;
  final int initialIndex;
  final WmsTabController? controller;

  /// Optional count badges by tab label (e.g. {'Approvals': 3}); a tab
  /// with no entry or a count of 0 shows none.
  final Map<String, int> badges;

  const WmsTabScaffold({
    super.key,
    required this.tabLabels,
    required this.tabViews,
    this.initialIndex = 0,
    this.controller,
    this.badges = const {},
  }) : assert(tabLabels.length == tabViews.length);

  @override
  State<WmsTabScaffold> createState() => _WmsTabScaffoldState();
}

class _WmsTabScaffoldState extends State<WmsTabScaffold> {
  late int active = widget.controller?.index ?? widget.initialIndex;
  final _scroll = ScrollController();
  final _tabKeys = <int, GlobalKey>{};
  bool _moreLeft = false, _moreRight = false;

  GlobalKey _keyFor(int i) => _tabKeys.putIfAbsent(i, GlobalKey.new);

  /// Edge fades show only when tabs are actually hidden on that side.
  void _updateFades() {
    if (!_scroll.hasClients) return;
    final p = _scroll.position;
    final left = p.pixels > 2;
    final right = p.pixels < p.maxScrollExtent - 2;
    if (left != _moreLeft || right != _moreRight) {
      setState(() {
        _moreLeft = left;
        _moreRight = right;
      });
    }
  }

  /// Keeps the active tab fully on-screen (phones), also after an external
  /// jump (header button / drill-down).
  void _revealActive() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = _tabKeys[active]?.currentContext?.findRenderObject();
      // Scroll only this tab strip. Scrollable.ensureVisible would also scroll
      // every ancestor, i.e. the whole page, to centre the strip vertically.
      if (box != null && _scroll.hasClients) {
        _scroll.position.ensureVisible(box, alignment: 0.5, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      }
      _updateFades();
    });
  }

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_onControllerChanged);
    _scroll.addListener(_updateFades);
    _revealActive();
  }

  @override
  void didUpdateWidget(covariant WmsTabScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onControllerChanged);
      widget.controller?.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onControllerChanged);
    _scroll.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    setState(() => active = widget.controller!.index);
    _revealActive();
  }

  void _select(int i) {
    setState(() => active = i);
    widget.controller?._selectAndNotify(i);
    _revealActive();
  }

  @override
  Widget build(BuildContext context) {
    final phone = MediaQuery.sizeOf(context).width < 640;
    // Count pill after a tab's label (brand tint; inverted on the active
    // phone pill).
    Widget labelWithBadge(int i, Text label, {required bool onBlue}) {
      final n = widget.badges[widget.tabLabels[i]] ?? 0;
      if (n <= 0) return label;
      return Row(mainAxisSize: MainAxisSize.min, children: [
        label,
        const SizedBox(width: 6),
        Container(
          key: ValueKey('tab-badge-${widget.tabLabels[i]}'),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          constraints: const BoxConstraints(minWidth: 18),
          decoration: BoxDecoration(
            color: onBlue ? Colors.white.withValues(alpha: 0.25) : AppColors.blue50,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            n > 99 ? '99+' : '$n',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: onBlue ? Colors.white : AppColors.blue600),
          ),
        ),
      ]);
    }

    final items = List.generate(widget.tabLabels.length, (i) {
                final isActive = i == active;
                if (phone) {
                  // Phones: swipeable pills -- clearly a scrollable row, and the
                  // active tab reads at a glance.
                  return Padding(
                    key: _keyFor(i),
                    padding: const EdgeInsets.only(right: 8, top: 2, bottom: 2),
                    child: Material(
                      color: isActive ? AppColors.blue600 : AppColors.card,
                      shape: StadiumBorder(
                        side: BorderSide(color: isActive ? AppColors.blue600 : AppColors.border),
                      ),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () => _select(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                          child: labelWithBadge(
                            i,
                            Text(
                              widget.tabLabels[i],
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: isActive ? Colors.white : AppColors.textSoft,
                              ),
                            ),
                            onBlue: isActive,
                          ),
                        ),
                      ),
                    ),
                  );
                }
                // Desktop: semibold labels, a 2 px brand indicator under the
                // active tab, a soft tint on hover (150 ms).
                return Padding(
                  key: _keyFor(i),
                  padding: const EdgeInsets.only(right: 4),
                  child: InkWell(
                    onTap: () => _select(i),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                    hoverColor: AppColors.blue50,
                    child: AnimatedContainer(
                      duration: AppColors.anim(const Duration(milliseconds: 150)),
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: isActive ? AppColors.blue600 : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                      child: labelWithBadge(
                        i,
                        Text(
                          widget.tabLabels[i],
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                            color: isActive ? AppColors.blue600 : AppColors.textSoft,
                          ),
                        ),
                        onBlue: false,
                      ),
                    ),
                  ),
                );
              });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Phones: one row of pills that scrolls sideways (edge fades show
        // there is more), never wrapping onto a second line.
        if (phone)
          SizedBox(
            height: 40,
            child: Stack(children: [
              NotificationListener<ScrollMetricsNotification>(
                onNotification: (_) {
                  _updateFades();
                  return false;
                },
                child: HorizontalScrollArea(
                  controller: _scroll,
                  showScrollbar: false,
                  child: Row(children: items),
                ),
              ),
              if (_moreLeft) _fade(left: true),
              if (_moreRight) _fade(left: false),
            ]),
          )
        else
        Container(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Stack(children: [
            NotificationListener<ScrollMetricsNotification>(
              onNotification: (_) {
                _updateFades();
                return false;
              },
              // Mouse click-and-drag scrolls the strip on the web (the edge
              // fades are its affordance, so no scrollbar).
              child: HorizontalScrollArea(
            controller: _scroll,
            showScrollbar: false,
            child: Row(
              children: items,
            ),
              ),
            ),
            if (_moreLeft) _fade(left: true),
            if (_moreRight) _fade(left: false),
          ]),
        ),
        const SizedBox(height: 24),
        if (active >= 0 && active < widget.tabViews.length)
          widget.tabViews[active],
      ],
    );
  }

  Widget _fade({required bool left}) => Positioned(
        left: left ? 0 : null,
        right: left ? null : 0,
        top: 0,
        bottom: 0,
        child: IgnorePointer(
          child: Container(
            width: 28,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: left ? Alignment.centerRight : Alignment.centerLeft,
                end: left ? Alignment.centerLeft : Alignment.centerRight,
                colors: [AppColors.bg.withValues(alpha: 0), AppColors.bg],
              ),
            ),
          ),
        ),
      );
}
