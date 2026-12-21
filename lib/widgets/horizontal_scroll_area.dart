import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// A horizontally scrolling area that is actually usable with a mouse on
/// the web, for wide tables, kanban boards and tab strips.
///
/// Flutter's default scroll behavior only lets touch/stylus/trackpad *drag*
/// a scroll view, and Material adds automatic scrollbars to vertical scroll
/// views only. A plain `SingleChildScrollView(scrollDirection:
/// Axis.horizontal)` therefore had no way for a mouse user to reach the
/// hidden right-hand columns except Shift+wheel, which few people know.
/// This widget fixes that locally:
///
///  * mouse drag (click-and-drag) scrolls the area sideways -- enabled for
///    this one scroll view only, NOT app-wide: the [child] gets the
///    surrounding [ScrollBehavior] back, so text selection by mouse drag in
///    text fields, `SelectableText` and drag handles elsewhere keep working;
///  * an optional [Scrollbar] with its own [ScrollController] (thumb always
///    visible when [thumbVisibility] is true; painted only when the content
///    actually overflows), which can be grabbed and dragged;
///  * Shift+wheel and trackpad horizontal swipes keep working as before, and
///    a plain vertical mouse wheel over the area still scrolls the page
///    (a horizontal scroll view never consumes vertical wheel deltas).
class HorizontalScrollArea extends StatefulWidget {
  final Widget child;

  /// Optional external controller (e.g. a tab strip that tracks its own
  /// scroll offset). When null the widget owns one.
  final ScrollController? controller;

  /// Shows a [Scrollbar] for the area. Off for strips that already show
  /// their own affordance (edge fades on the tab bar).
  final bool showScrollbar;

  /// Keeps the scrollbar thumb visible (when there is something to scroll)
  /// instead of only on hover/scroll.
  final bool thumbVisibility;

  /// Which edge the scrollbar is drawn along (defaults to the bottom).
  final ScrollbarOrientation? scrollbarOrientation;

  final EdgeInsetsGeometry? padding;

  const HorizontalScrollArea({
    super.key,
    required this.child,
    this.controller,
    this.showScrollbar = true,
    this.thumbVisibility = true,
    this.scrollbarOrientation,
    this.padding,
  });

  /// The devices that may drag-scroll a [HorizontalScrollArea].
  static const Set<PointerDeviceKind> dragDevices = {
    PointerDeviceKind.touch,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.mouse,
    PointerDeviceKind.unknown,
  };

  @override
  State<HorizontalScrollArea> createState() => _HorizontalScrollAreaState();
}

class _HorizontalScrollAreaState extends State<HorizontalScrollArea> {
  ScrollController? _own;

  ScrollController get _controller => widget.controller ?? (_own ??= ScrollController());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = ScrollConfiguration.of(context);
    Widget scroller = SingleChildScrollView(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      padding: widget.padding,
      // Descendants (cells with text fields, nested lists) get the app's
      // normal behavior back -- mouse drag stays text selection there.
      child: ScrollConfiguration(behavior: base, child: widget.child),
    );
    if (widget.showScrollbar) {
      scroller = Scrollbar(
        controller: _controller,
        thumbVisibility: widget.thumbVisibility,
        scrollbarOrientation: widget.scrollbarOrientation,
        // Only this area's own scroll view drives the thumb, never a nested
        // scrollable inside a cell.
        notificationPredicate: (n) => n.depth == 0,
        child: scroller,
      );
    }
    return ScrollConfiguration(
      // Mouse drag for this scroll view; no second, automatic scrollbar.
      behavior: base.copyWith(
        dragDevices: HorizontalScrollArea.dragDevices,
        scrollbars: false,
      ),
      child: scroller,
    );
  }
}
