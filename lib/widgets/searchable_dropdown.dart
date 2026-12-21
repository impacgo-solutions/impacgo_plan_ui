import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Lists with more options than this open the searchable popup. 0 = every
/// dropdown in the app gets search, so the experience is the same in every
/// module whatever the list length.
const int kSearchableDropdownThreshold = 0;

/// Drop-in replacement for [DropdownButtonFormField]: the closed field looks
/// and behaves exactly the same (decoration, hint, validation, Form
/// integration), but tapping it opens a popup with a search box that filters
/// the options as you type -- letters or numbers, matched anywhere in the
/// option's text (or its value).
class SearchableDropdownFormField<T> extends StatefulWidget {
  const SearchableDropdownFormField({
    super.key,
    required this.items,
    required this.onChanged,
    this.value,
    this.initialValue,
    this.decoration,
    this.hint,
    this.isExpanded = false,
    this.isDense = true,
    this.onAddCustom,
    this.addCustomLabel = 'Add custom…',
  });

  final List<DropdownMenuItem<T>>? items;
  final ValueChanged<T?>? onChanged;
  final T? value;
  final T? initialValue;
  final InputDecoration? decoration;
  final Widget? hint;
  final bool isExpanded;
  final bool isDense;

  /// When set, the popup ends with an "Add custom…" row. It receives what the
  /// user had typed in the search box (a suggested name) and returns the
  /// value of the newly created option, which is then selected; null = the
  /// user cancelled (the popup stays open).
  final Future<T?> Function(String suggested)? onAddCustom;
  final String addCustomLabel;

  @override
  State<SearchableDropdownFormField<T>> createState() => _SearchableDropdownFormFieldState<T>();
}

class _SearchableDropdownFormFieldState<T> extends State<SearchableDropdownFormField<T>> {
  final _fieldKey = GlobalKey<FormFieldState<T>>();

  bool get _searchable =>
      widget.onChanged != null &&
      ((widget.items?.length ?? 0) > kSearchableDropdownThreshold || widget.onAddCustom != null);

  Future<void> _open() async {
    final field = _fieldKey.currentState;
    if (field == null) return;
    final picked = await showSearchableDropdownMenu<T>(
      context,
      items: widget.items ?? const [],
      selected: field.value,
      onAddCustom: widget.onAddCustom,
      addCustomLabel: widget.addCustomLabel,
    );
    if (picked == null || !mounted) return;
    // didChange updates the field's own value AND calls onChanged, exactly
    // like picking from the stock menu.
    _fieldKey.currentState?.didChange(picked.value);
  }

  @override
  Widget build(BuildContext context) {
    final field = DropdownButtonFormField<T>(
      key: _fieldKey,
      items: widget.items,
      onChanged: widget.onChanged,
      // ignore: deprecated_member_use
      value: widget.value,
      initialValue: widget.initialValue,
      decoration: widget.decoration,
      hint: widget.hint,
      isExpanded: widget.isExpanded,
      isDense: widget.isDense,
    );
    if (!_searchable) return field;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _open,
        child: IgnorePointer(child: field),
      ),
    );
  }
}

/// Searchable counterpart of the plain (non-form) [DropdownButton], for
/// filter bars and toolbars.
class SearchableDropdownButton<T> extends StatelessWidget {
  const SearchableDropdownButton({
    super.key,
    required this.items,
    required this.onChanged,
    this.value,
    this.hint,
    this.isDense = false,
    this.isExpanded = false,
    this.style,
    this.icon,
    this.underline,
  });

  final List<DropdownMenuItem<T>>? items;
  final ValueChanged<T?>? onChanged;
  final T? value;
  final Widget? hint;
  final bool isDense;
  final bool isExpanded;
  final TextStyle? style;
  final Widget? icon;
  final Widget? underline;

  @override
  Widget build(BuildContext context) {
    final button = DropdownButton<T>(
      items: items,
      onChanged: onChanged,
      value: value,
      hint: hint,
      isDense: isDense,
      isExpanded: isExpanded,
      style: style,
      icon: icon,
      underline: underline,
    );
    if (onChanged == null || (items?.length ?? 0) <= kSearchableDropdownThreshold) return button;
    return Builder(
      builder: (context) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () async {
            final picked = await showSearchableDropdownMenu<T>(context, items: items ?? const [], selected: value);
            if (picked != null) onChanged!(picked.value);
          },
          child: IgnorePointer(child: button),
        ),
      ),
    );
  }
}

/// The text a [DropdownMenuItem] shows, pulled out of its child widget tree
/// (Text / RichText, and anything wrapping them: Row, Padding, Column ...),
/// so the search matches what the user actually sees.
String dropdownItemSearchText(DropdownMenuItem<Object?> item) {
  final buf = StringBuffer();
  void visit(Object? w, int depth) {
    if (w == null || depth > 12) return;
    if (w is Text) {
      buf.write(' ${w.data ?? w.textSpan?.toPlainText() ?? ''}');
      return;
    }
    if (w is RichText) {
      buf.write(' ${w.text.toPlainText()}');
      return;
    }
    if (w is! Widget) return;
    final dynamic d = w;
    try {
      visit(d.child, depth + 1);
    } catch (_) {}
    try {
      final children = d.children;
      if (children is List) {
        for (final c in children) {
          visit(c, depth + 1);
        }
      }
    } catch (_) {}
  }

  visit(item.child, 0);
  if (item.value != null) buf.write(' ${item.value}');
  return buf.toString().toLowerCase();
}

/// Opens the search popup anchored under (or above, if there's no room)
/// the widget [context] belongs to. Returns the picked item wrapped in a
/// record (so picking a null-valued option like "All" is distinguishable
/// from dismissing), or null when dismissed.
Future<({T? value})?> showSearchableDropdownMenu<T>(
  BuildContext context, {
  required List<DropdownMenuItem<T>> items,
  T? selected,
  Future<T?> Function(String suggested)? onAddCustom,
  String addCustomLabel = 'Add custom…',
}) {
  final box = context.findRenderObject() as RenderBox?;
  final overlay = Navigator.of(context).overlay?.context.findRenderObject() as RenderBox?;
  if (box == null || overlay == null || !box.hasSize) return Future.value(null);
  final topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);
  final anchor = topLeft & box.size;
  return Navigator.of(context).push<({T? value})>(_SearchMenuRoute<T>(
    anchor: anchor,
    items: items,
    selected: selected,
    onAddCustom: onAddCustom,
    addCustomLabel: addCustomLabel,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    capturedThemes: InheritedTheme.capture(from: context, to: Navigator.of(context).context),
  ));
}

class _SearchMenuRoute<T> extends PopupRoute<({T? value})> {
  _SearchMenuRoute({
    required this.anchor,
    required this.items,
    required this.selected,
    required this.barrierLabel,
    required this.capturedThemes,
    this.onAddCustom,
    this.addCustomLabel = 'Add custom…',
  });

  final Rect anchor;
  final List<DropdownMenuItem<T>> items;
  final T? selected;
  final Future<T?> Function(String suggested)? onAddCustom;
  final String addCustomLabel;
  final CapturedThemes capturedThemes;

  @override
  final String barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 120);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    return capturedThemes.wrap(LayoutBuilder(builder: (context, constraints) {
      final screen = constraints.biggest;
      final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
      const margin = 8.0;
      final width = anchor.width.clamp(220.0, (screen.width - 2 * margin).clamp(220.0, double.infinity));
      final left = anchor.left.clamp(margin, (screen.width - width - margin).clamp(margin, double.infinity));
      final spaceBelow = screen.height - viewInsets - anchor.bottom - margin;
      final spaceAbove = anchor.top - margin;
      final below = spaceBelow >= 260 || spaceBelow >= spaceAbove;
      final space = below ? spaceBelow : spaceAbove;
      // Cramped (short window, soft keyboard open, field scrolled to an
      // edge): neither side has room for a usable list. The old fixed
      // 160px minimum then pushed the menu's bottom off-screen / behind
      // the keyboard; instead pin it inside the visible area so every item
      // stays reachable by scrolling the list.
      final cramped = space < 160;
      final visibleHeight = screen.height - viewInsets;
      final maxHeight = cramped
          ? (visibleHeight - 2 * margin).clamp(0.0, 380.0)
          : space.clamp(160.0, 380.0);
      return Stack(children: [
        Positioned(
          left: left,
          width: width,
          top: cramped ? margin : (below ? anchor.bottom + 4 : null),
          bottom: cramped ? null : (below ? null : screen.height - anchor.top + 4),
          child: FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: _SearchMenu<T>(
              items: items,
              selected: selected,
              maxHeight: maxHeight,
              onAddCustom: onAddCustom,
              addCustomLabel: addCustomLabel,
            ),
          ),
        ),
      ]);
    }));
  }
}

class _SearchMenu<T> extends StatefulWidget {
  const _SearchMenu({
    required this.items,
    required this.selected,
    required this.maxHeight,
    this.onAddCustom,
    this.addCustomLabel = 'Add custom…',
  });

  final List<DropdownMenuItem<T>> items;
  final T? selected;
  final double maxHeight;
  final Future<T?> Function(String suggested)? onAddCustom;
  final String addCustomLabel;

  @override
  State<_SearchMenu<T>> createState() => _SearchMenuState<T>();
}

class _SearchMenuState<T> extends State<_SearchMenu<T>> {
  final _query = TextEditingController();
  late final List<String> _texts = [for (final i in widget.items) dropdownItemSearchText(i)];
  List<int> _visible = const [];

  @override
  void initState() {
    super.initState();
    _visible = List.generate(widget.items.length, (i) => i);
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _filter(String q) {
    final terms = q.toLowerCase().split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    setState(() {
      _visible = [
        for (var i = 0; i < widget.items.length; i++)
          if (terms.every(_texts[i].contains)) i,
      ];
    });
  }

  Future<void> _addCustom() async {
    final created = await widget.onAddCustom!(_query.text.trim());
    if (created != null && mounted) Navigator.of(context).pop((value: created));
  }

  void _pick(DropdownMenuItem<T> item) {
    if (!item.enabled) return;
    item.onTap?.call();
    Navigator.of(context).pop((value: item.value));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      color: theme.colorScheme.surface,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
              child: TextField(
                controller: _query,
                autofocus: true,
                onChanged: _filter,
                onSubmitted: (_) {
                  final enabled = _visible.where((i) => widget.items[i].enabled).toList();
                  if (enabled.length == 1) _pick(widget.items[enabled.first]);
                },
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Search…',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  prefixIconConstraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                  suffixIcon: _query.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: () {
                            _query.clear();
                            _filter('');
                          },
                        ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                ),
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: _visible.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(18),
                      child: Text('No matches',
                          textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: AppColors.textSoft)),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemCount: _visible.length,
                      itemBuilder: (context, i) {
                        final item = widget.items[_visible[i]];
                        final isSelected = item.value == widget.selected && widget.selected != null;
                        return InkWell(
                          onTap: item.enabled ? () => _pick(item) : null,
                          child: Container(
                            color: isSelected ? theme.colorScheme.primary.withValues(alpha: 0.08) : null,
                            constraints: const BoxConstraints(minHeight: 40),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            alignment: AlignmentDirectional.centerStart,
                            child: DefaultTextStyle.merge(
                              style: TextStyle(
                                fontSize: 13,
                                color: item.enabled ? theme.colorScheme.onSurface : theme.disabledColor,
                                fontWeight: isSelected ? FontWeight.w600 : null,
                              ),
                              child: item.child,
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (widget.onAddCustom != null) ...[
              const Divider(height: 1),
              InkWell(
                key: const ValueKey('add-custom-option'),
                onTap: _addCustom,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(
                    children: [
                      Icon(Icons.add_circle_outline, size: 18, color: theme.colorScheme.primary),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          widget.addCustomLabel,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
