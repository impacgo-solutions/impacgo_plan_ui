import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// A filter dropdown built entirely in-app-style (rounded card panel, hover
/// highlight + checkmark per row, arrow that flips open/closed) instead of
/// Flutter's plain native `DropdownButton` menu, which looked like a bare
/// system control bolted onto the page. Used for every filter dropdown in
/// the app (People, Benefits, Attendance) via a single shared component, so
/// improving it here upgrades all of them at once.
class AppFilterDropdown<T> extends StatefulWidget {
  final T value;
  final List<T> options;
  final ValueChanged<T> onChanged;
  final String Function(T)? labelBuilder;
  final double width;

  /// Optional small caption shown above the dropdown box (e.g. "Department"),
  /// matching the Reports & Analytics filter bar's labelled-field style.
  final String? label;

  const AppFilterDropdown({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.labelBuilder,
    this.width = 200,
    this.label,
  });

  @override
  State<AppFilterDropdown<T>> createState() => _AppFilterDropdownState<T>();
}

class _AppFilterDropdownState<T> extends State<AppFilterDropdown<T>> {
  final _layerLink = LayerLink();
  final _targetKey = GlobalKey();
  OverlayEntry? _entry;
  bool _open = false;
  bool _hovered = false;

  String _label(T v) => widget.labelBuilder?.call(v) ?? v.toString();

  @override
  void dispose() {
    _entry?.remove();
    super.dispose();
  }

  void _toggle() => _open ? _close() : _openMenu();

  void _openMenu() {
    _entry = OverlayEntry(builder: _buildMenu);
    Overlay.of(context).insert(_entry!);
    setState(() => _open = true);
  }

  void _close() {
    _entry?.remove();
    _entry = null;
    if (mounted) setState(() => _open = false);
  }

  void _select(T option) {
    _close();
    widget.onChanged(option);
  }

  /// Where the menu goes: below the box by default, flipped above it when
  /// there is more room there (filter near the bottom of a short window or
  /// above the soft keyboard), with its height capped to the space actually
  /// visible and shifted left if it would run past the right screen edge --
  /// so the menu is never cut off and every option can be scrolled to.
  ({bool below, double maxHeight, double dx}) _menuPlacement(BuildContext context) {
    const menuMax = 330.0, gap = 44.0, margin = 8.0;
    final rb = _targetKey.currentContext?.findRenderObject();
    if (rb is! RenderBox || !rb.hasSize) return (below: true, maxHeight: menuMax, dx: 0.0);
    final media = MediaQuery.of(context);
    final topLeft = rb.localToGlobal(Offset.zero);
    final spaceBelow = media.size.height - media.viewInsets.bottom - topLeft.dy - gap - margin;
    final spaceAbove = topLeft.dy - 4 - margin;
    final below = spaceBelow >= menuMax || spaceBelow >= spaceAbove;
    final maxHeight = (below ? spaceBelow : spaceAbove).clamp(0.0, menuMax);
    final overflowRight = topLeft.dx + widget.width - (media.size.width - margin);
    final dx = overflowRight > 0 ? -overflowRight.clamp(0.0, (topLeft.dx - margin).clamp(0.0, double.infinity)) : 0.0;
    return (below: below, maxHeight: maxHeight, dx: dx);
  }

  Widget _buildMenu(BuildContext context) {
    final place = _menuPlacement(context);
    return Stack(
      children: [
        // Transparent full-screen barrier: tapping anywhere outside the menu
        // (including scrolling the page behind it) closes it.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _close,
          ),
        ),
        CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          followerAnchor: place.below ? Alignment.topLeft : Alignment.bottomLeft,
          offset: Offset(place.dx, place.below ? 44 : -4),
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: widget.width,
              constraints: BoxConstraints(maxHeight: place.maxHeight),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: _FilterMenu<T>(
                options: widget.options,
                value: widget.value,
                label: _label,
                onSelect: _select,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = _open || _hovered;
    final box = CompositedTransformTarget(
      key: _targetKey,
      link: _layerLink,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: InkWell(
          onTap: _toggle,
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: AppColors.anim(const Duration(milliseconds: 150)),
            height: 40,
            padding: const EdgeInsets.only(left: 12, right: 8),
            decoration: BoxDecoration(
              color: AppColors.card,
              border: Border.all(
                color: active ? AppColors.blue500 : AppColors.border,
                width: active ? 1.4 : 1,
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: AppColors.blue500.withValues(alpha: 0.14),
                        blurRadius: 6,
                        offset: const Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                // The filter's name sits inside the box ("Status  All"), so
                // every control in a filter bar is the same 40 px and their
                // tops line up -- no label floating above some of them.
                if (widget.label != null) ...[
                  // Shrinks (with an ellipsis) before the value does, so a
                  // narrow filter never overflows.
                  Flexible(
                    flex: 2,
                    child: Text(
                      widget.label!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: AppColors.textFaint),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  flex: 3,
                  child: Text(
                    _label(widget.value),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: widget.label != null ? FontWeight.w500 : FontWeight.w400,
                      color: active ? AppColors.text : (widget.label != null ? AppColors.text : AppColors.textSoft),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: Icon(
                    Icons.keyboard_arrow_down,
                    size: 18,
                    color: active ? AppColors.blue600 : AppColors.textFaint,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return SizedBox(
      width: widget.width,
      child: box,
    );
  }
}

/// The open menu: a search box (filters as you type, letters or numbers)
/// over the option rows. Enter picks the only remaining match.
class _FilterMenu<T> extends StatefulWidget {
  final List<T> options;
  final T value;
  final String Function(T) label;
  final ValueChanged<T> onSelect;

  const _FilterMenu({required this.options, required this.value, required this.label, required this.onSelect});

  @override
  State<_FilterMenu<T>> createState() => _FilterMenuState<T>();
}

class _FilterMenuState<T> extends State<_FilterMenu<T>> {
  final _query = TextEditingController();
  late List<T> _visible = widget.options;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _filter(String q) {
    final terms = q.toLowerCase().split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    setState(() {
      _visible = [
        for (final o in widget.options)
          if (terms.every(widget.label(o).toLowerCase().contains)) o,
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
          child: TextField(
            controller: _query,
            autofocus: true,
            onChanged: _filter,
            onSubmitted: (_) {
              if (_visible.length == 1) widget.onSelect(_visible.first);
            },
            style: TextStyle(fontSize: 13, color: AppColors.text),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Search…',
              prefixIcon: Icon(Icons.search, size: 17, color: AppColors.textFaint),
              prefixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
            ),
          ),
        ),
        Flexible(
          child: _visible.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text('No matches',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: AppColors.textSoft)),
                )
              : ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(top: 2, bottom: 6),
                  children: [
                    for (final o in _visible)
                      _OptionRow(label: widget.label(o), selected: o == widget.value, onTap: () => widget.onSelect(o)),
                  ],
                ),
        ),
      ],
    );
  }
}

class _OptionRow extends StatefulWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _OptionRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_OptionRow> createState() => _OptionRowState();
}

class _OptionRowState extends State<_OptionRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final highlighted = _hovered || widget.selected;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        child: Container(
          color: highlighted ? AppColors.blue50 : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w400,
                    color: widget.selected ? AppColors.blue600 : AppColors.text,
                  ),
                ),
              ),
              if (widget.selected)
                Icon(Icons.check, size: 15, color: AppColors.blue600),
            ],
          ),
        ),
      ),
    );
  }
}
