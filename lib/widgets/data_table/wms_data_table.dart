import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../empty_state.dart';
import '../illustration.dart';
import '../section_card.dart' show CardDepth;
import '../horizontal_scroll_area.dart';
import 'table_sort.dart';

export 'table_sort.dart';

/// Ported from app.js `tableHtml(headers, rows, opts)` / `.table-wrap`.
/// Wraps Flutter's DataTable (heading style/colors already set in
/// AppTheme.dataTableTheme) — arbitrary rich cell widgets (badges, chips,
/// icon-buttons, avatars) are fully supported via DataCell, and
/// `showCheckboxColumn: false` gives row-tap-to-navigate without a selection
/// checkbox column, matching the source's `row-click` behavior exactly.
///
/// FP12: when there are more than [pageSize] rows the table paginates on the
/// client automatically (only the current page's rows are built), with a
/// footer matching the app's pager styling. Row indexes passed to
/// [onRowTap] and [highlightRowIndex] stay indexes into the FULL [rows]
/// list, so callers need no changes; rows keep the caller's order (any
/// sorting is the caller's), and the page holding [highlightRowIndex] is
/// shown automatically.
///
/// UI-01: wide tables scroll horizontally with an always-visible scrollbar
/// (the Projects table's Timeline column used to be clipped at 1440 px with
/// no scroll affordance).
class WmsDataTable extends StatefulWidget {
  final List<String> headers;
  final List<List<Widget>> rows;
  final Set<int> numericCols;
  final void Function(int rowIndex)? onRowTap;
  final String emptyMessage;
  /// Optional headline above [emptyMessage] in the empty state (the
  /// message then reads as the supporting line).
  final String? emptyTitle;
  /// Explicit empty-state art; when null it is picked from the caption.
  final HrmsIllustration? emptyIllustration;
  final bool bordered;
  /// Tints this row (e.g. amber) so a caller landing here from a
  /// notification email's "Open Now" link can see which real record it
  /// pointed at, without needing per-row scroll -- see
  /// pendingDeepLinkIdProvider and each approval screen's usage.
  final int? highlightRowIndex;

  /// Rows per page once the table exceeds it. Null disables pagination.
  final int? pageSize;

  /// Column sorting: the columns in [sortableCols] get a clickable header
  /// with a ↑ / ↓ indicator for [sort] (⇅ while not sorted by that column);
  /// a tap reports the next state ([TableSort.tap]: ascending ->
  /// descending -> default) through [onSortChanged]. The caller orders
  /// [rows] (client-side with sortRows, or by re-fetching from the
  /// server) -- this widget only shows the state. On phones, where cards
  /// replace the header row, a "Sort by" bar offers the same choices.
  final TableSort sort;
  final ValueChanged<TableSort>? onSortChanged;
  final Set<int> sortableCols;

  /// Tallest a row may grow. Unlimited by default, so a row is as tall as
  /// its content and long text never spills over the next row.
  final double dataRowMaxHeight;

  /// When the caller gives no [onRowTap], tapping a row opens a Details
  /// view listing every column of that row in full (nothing cut off).
  /// Editing grids -- rows full of inputs -- pass false.
  final bool showRowDetails;

  /// Phones (< 600 px): show each row as a card (title, label / value
  /// pairs, actions at the bottom) instead of a sideways-scrolling table.
  final bool phoneCards;

  /// The Details view's title, from the row index (default: the row's
  /// first column).
  final String Function(int rowIndex)? rowDetailsTitle;

  static const int defaultPageSize = 50;

  const WmsDataTable({
    super.key,
    required this.headers,
    required this.rows,
    this.numericCols = const {},
    this.onRowTap,
    this.emptyMessage = "No records found.",
    this.emptyTitle,
    this.emptyIllustration,
    this.bordered = true,
    this.highlightRowIndex,
    this.pageSize = defaultPageSize,
    this.sort = TableSort.none,
    this.onSortChanged,
    this.sortableCols = const {},
    this.dataRowMaxHeight = double.infinity,
    this.showRowDetails = true,
    this.rowDetailsTitle,
    this.phoneCards = true,
  });

  @override
  State<WmsDataTable> createState() => _WmsDataTableState();
}

class _WmsDataTableState extends State<WmsDataTable> {
  final ScrollController _hScroll = ScrollController();
  int _page = 0;

  // ── sticky header ─────────────────────────────────────────────────────────
  // While the page (the nearest vertical scroll view) scrolls the header row
  // out of sight, the header labels are pinned at the top of the visible
  // area over the rows below. Their positions / widths are measured from the
  // real rendered table (never a second copy of the rows -- cells may hold
  // focusable inputs), and the pinned row sits inside the same horizontal
  // scroll view, so it always lines up with the columns and moves with them.
  static const double _columnSpacing = 28;
  static const double _horizontalMargin = 16;
  final GlobalKey _tableKey = GlobalKey();
  final ValueNotifier<double> _stickyOffset = ValueNotifier(0);
  ScrollPosition? _pagePosition;

  /// (left, width) of every column in the real table, measured on layout.
  List<(double, double)> _columns = const [];

  /// The real table's RenderTable (DataTable lays its rows out as a Table).
  RenderTable? _findRenderTable(RenderObject? root) {
    RenderTable? found;
    void visit(RenderObject o) {
      if (found != null) return;
      if (o is RenderTable) {
        found = o;
        return;
      }
      o.visitChildren(visit);
    }

    if (root != null) visit(root);
    return found;
  }

  void _measureColumns(RenderObject stack) {
    final table = _findRenderTable(stack);
    if (table == null || !table.hasSize || table.columns == 0) return;
    final cols = <(double, double)>[];
    for (var x = 0; x < table.columns; x++) {
      final cell = table.column(x).firstOrNull;
      if (cell == null || !cell.hasSize) return;
      final dx = (cell.parentData as TableCellParentData).offset.dx;
      cols.add((dx, cell.size.width));
    }
    _columns = cols;
  }

  double get _headingHeight => DataTableTheme.of(context).headingRowHeight ?? 56;

  void _attachPageScroll() {
    final position = Scrollable.maybeOf(context, axis: Axis.vertical)?.position;
    if (identical(position, _pagePosition)) return;
    _pagePosition?.removeListener(_updateSticky);
    _pagePosition = position;
    _pagePosition?.addListener(_updateSticky);
  }

  /// How far the pinned header sits below the table's top edge: 0 while the
  /// real header is visible; never past the last row.
  void _updateSticky() {
    if (!mounted) return;
    final position = _pagePosition;
    final table = _tableKey.currentContext?.findRenderObject();
    final viewport = position?.context.notificationContext?.findRenderObject();
    var offset = 0.0;
    if (table is RenderBox && table.attached && table.hasSize && viewport is RenderBox && viewport.attached) {
      final top = table.localToGlobal(Offset.zero, ancestor: viewport).dy;
      final maxOffset = table.size.height - _headingHeight - widget.dataRowMaxHeight.clamp(48, 72);
      if (top < 0 && maxOffset > 0) {
        offset = (-top).clamp(0, maxOffset).toDouble();
        _measureColumns(table);
      }
    }
    if ((offset - _stickyOffset.value).abs() > 0.5 || (offset == 0 && _stickyOffset.value != 0)) {
      _stickyOffset.value = offset;
    }
  }

  // Rows per page: the caller's default until the user picks another size
  // in the pager.
  int? _userPageSize;
  int get _pageSize => _userPageSize ?? widget.pageSize ?? 0;
  // Once the user has picked a page size the pager stays, so they can
  // always change it back.
  bool get _paginated =>
      _pageSize > 0 && (widget.rows.length > _pageSize || (_userPageSize != null && widget.rows.length > _pageSizes.first));
  int get _pageCount => _paginated ? ((widget.rows.length - 1) ~/ _pageSize) + 1 : 1;

  @override
  void initState() {
    super.initState();
    _jumpToHighlight();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attachPageScroll();
  }

  @override
  void didUpdateWidget(WmsDataTable old) {
    super.didUpdateWidget(old);
    // A new order starts from its first page (filters are the caller's and
    // stay as they are).
    if (widget.sort != old.sort) _page = 0;
    if (widget.highlightRowIndex != old.highlightRowIndex) _jumpToHighlight();
    if (_page >= _pageCount) _page = _pageCount - 1;
  }

  bool get _sortable => widget.onSortChanged != null && widget.sortableCols.isNotEmpty;

  bool _isSortable(int col) => _sortable && widget.sortableCols.contains(col);

  /// A header cell: plain text, or text + ↑ / ↓ / ⇅ that sorts on tap.
  Widget _headerLabel(int i) {
    final text = Text(widget.headers[i]);
    if (!_isSortable(i)) return text;
    final active = widget.sort.column == i;
    final asc = widget.sort.ascending;
    final next = widget.sort.tap(i);
    final hint = !next.isActive
        ? 'Clear sorting'
        : 'Sort ${next.ascending ? 'ascending' : 'descending'}';
    return Semantics(
      button: true,
      label: '${widget.headers[i]}, '
          '${active ? (asc ? 'sorted ascending' : 'sorted descending') : 'not sorted'}. $hint',
      excludeSemantics: true,
      child: Tooltip(
        message: hint,
        child: InkWell(
          key: ValueKey('wms-sort-header-$i'),
          borderRadius: BorderRadius.circular(4),
          onTap: () => widget.onSortChanged!(next),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: text),
                const SizedBox(width: 4),
                Icon(
                  active ? (asc ? Icons.arrow_upward : Icons.arrow_downward) : Icons.unfold_more,
                  key: ValueKey(
                    'wms-sort-indicator-$i-${active ? (asc ? 'asc' : 'desc') : 'none'}',
                  ),
                  size: active ? 14 : 13,
                  color: active ? AppColors.blue600 : AppColors.textFaint,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _jumpToHighlight() {
    final h = widget.highlightRowIndex;
    if (h != null && _paginated && h >= 0 && h < widget.rows.length) {
      _page = h ~/ _pageSize;
    }
  }

  @override
  void dispose() {
    _pagePosition?.removeListener(_updateSticky);
    _stickyOffset.dispose();
    _hScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    if (rows.isEmpty) {
      final empty = EmptyState(
        title: widget.emptyTitle,
        message: widget.emptyMessage,
        illustration: widget.emptyIllustration,
      );
      return widget.bordered ? _wrap(empty) : empty;
    }
    final start = _paginated ? _page * _pageSize : 0;
    final end = _paginated ? (start + _pageSize).clamp(0, rows.length) : rows.length;

    if (widget.phoneCards && widget.headers.length > 2 && MediaQuery.sizeOf(context).width < 600) {
      final sortable = [for (var i = 0; i < widget.headers.length; i++) if (_isSortable(i)) i];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (sortable.isNotEmpty) _phoneSortBar(sortable),
          _phoneCards(start, end),
          if (_paginated) ...[const SizedBox(height: 8), _wrap(_pager(start, end))],
        ],
      );
    }

    // A DataTable narrower than its available width would otherwise leave a
    // blank gap on the right (it sizes to its own content, not its parent) —
    // the ConstrainedBox below forces it to stretch to fill the screen
    // whenever its natural content width is smaller, while still allowing
    // horizontal scroll for wider content.
    final table = LayoutBuilder(
      // HorizontalScrollArea: always-visible thumb + mouse click-and-drag
      // scrolling on the web (a mouse could previously only reach hidden
      // columns via the thin thumb or Shift+wheel).
      builder: (context, constraints) => HorizontalScrollArea(
        controller: _hScroll,
        thumbVisibility: true,
        // Along the TOP edge, right under the header row: a tall table's
        // bottom edge is usually below the fold, where a bottom scrollbar
        // is no affordance at all (UI-01).
        scrollbarOrientation: ScrollbarOrientation.top,
        child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: _tableWithStickyHeader(
              // The Stack around the table loosens constraints, so the
              // full-width minimum is applied to the table itself too.
              minWidth: constraints.maxWidth.isFinite ? constraints.maxWidth : 0,
              buildTable: () => DataTable(
              showCheckboxColumn: false,
              columnSpacing: _columnSpacing,
              horizontalMargin: _horizontalMargin,
              dataRowMinHeight: 48,
              dataRowMaxHeight: widget.dataRowMaxHeight,
              columns: List.generate(
                widget.headers.length,
                (i) => DataColumn(
                  label: _headerLabel(i),
                  numeric: widget.numericCols.contains(i),
                ),
              ),
              rows: List.generate(end - start, (k) {
                final r = start + k;
                return DataRow(
                  color: r == widget.highlightRowIndex
                      ? WidgetStateProperty.all(AppColors.amberBg)
                      : null,
                  onSelectChanged: widget.onRowTap != null
                      ? (_) => widget.onRowTap!(r)
                      : widget.showRowDetails
                          ? (_) => _showRowDetails(r)
                          : null,
                  cells: List.generate(
                    widget.headers.length,
                    (c) => DataCell(_cell(r, c)),
                  ),
                );
              }),
            ),
            ),
          ),
        ),
    );
    // Recompute once laid out (sizes / scroll position may have changed).
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateSticky());
    final body = _paginated
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [table, _pager(start, end)],
          )
        : table;
    return widget.bordered ? _wrap(body) : body;
  }

  /// The full text of a cell when it is plain text (a Text / SelectableText,
  /// possibly inside simple wrappers), else null.
  static String? _plainText(Widget w) {
    if (w is Text) return w.data ?? w.textSpan?.toPlainText();
    if (w is SelectableText) return w.data ?? w.textSpan?.toPlainText();
    if (w is Tooltip && w.child != null) return _plainText(w.child!);
    if (w is Padding && w.child != null) return _plainText(w.child!);
    if (w is Align && w.child != null) return _plainText(w.child!);
    if (w is Center && w.child != null) return _plainText(w.child!);
    if (w is SizedBox && w.child != null) return _plainText(w.child!);
    if (w is ConstrainedBox && w.child != null) return _plainText(w.child!);
    return null;
  }

  static const _skipHeaders = {'', 'actions', 'action', 'details'};

  bool _isActionsColumn(int c) => const {'', 'actions', 'action'}.contains(widget.headers[c].trim().toLowerCase());

  /// A cell as shown: an Actions cell with three or more icon buttons
  /// becomes one "more" menu (same icons, labels and handlers; destructive
  /// ones red and last). One or two actions stay inline -- they are the
  /// fast path (e.g. Approve / Reject).
  Widget _cell(int r, int c) {
    final w = widget.rows[r][c];
    if (!_isActionsColumn(c)) return w;
    final actions = _iconActions(w);
    if (actions == null || actions.length < 3) return w;
    // Approver decisions stay one tap away -- never tucked into a menu.
    if (actions.any((a) => RegExp(r'approve|reject|send back|decline|accept', caseSensitive: false).hasMatch(a.label))) {
      return w;
    }
    return _RowActionsMenu(actions: actions);
  }

  /// The icon buttons inside a Row / Wrap action cell (looking through
  /// Padding / Tooltip / Flexible wrappers), or null when the cell holds
  /// anything else -- then it is left exactly as built.
  static List<_RowAction>? _iconActions(Widget w) {
    Widget unwrap(Widget x) {
      while (true) {
        if (x is Padding && x.child != null) {
          x = x.child!;
        } else if (x is Align && x.child != null) {
          x = x.child!;
        } else {
          return x;
        }
      }
    }

    final root = unwrap(w);
    final List<Widget> children;
    if (root is Row) {
      children = root.children;
    } else if (root is Wrap) {
      children = root.children;
    } else {
      return null;
    }
    final out = <_RowAction>[];
    for (var child in children) {
      String? tip;
      if (child is SizedBox && child.child == null) continue;
      if (child is Flexible) child = child.child;
      if (child is Tooltip && child.child != null) {
        tip = child.message;
        child = child.child!;
      }
      child = unwrap(child);
      if (child is! IconButton) return null;
      final label = child.tooltip ?? tip;
      if (label == null || label.trim().isEmpty) return null;
      final icon = child.icon;
      final color = icon is Icon ? icon.color : null;
      out.add(_RowAction(
        label: label,
        icon: icon is Icon ? icon.icon : null,
        onPressed: child.onPressed,
        destructive: color == AppColors.red ||
            RegExp(r'delete|remove|reject|cancel', caseSensitive: false).hasMatch(label),
      ));
    }
    return out;
  }

  /// Phones: the cards have no header row to tap, so sorting gets its own
  /// control -- "Sort by" a column plus an ascending / descending toggle.
  Widget _phoneSortBar(List<int> sortable) {
    final s = widget.sort;
    final active = s.isActive ? s.column : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          PopupMenuButton<int>(
            key: const ValueKey('wms-phone-sort'),
            tooltip: 'Sort',
            position: PopupMenuPosition.under,
            onSelected: (i) => widget.onSortChanged!(TableSort(column: i)),
            itemBuilder: (_) => [
              for (final i in sortable)
                PopupMenuItem<int>(
                  value: i,
                  height: 40,
                  child: Row(children: [
                    SizedBox(
                      width: 24,
                      child: i == active ? const Icon(Icons.check_rounded, size: 16, color: AppColors.blue600) : null,
                    ),
                    Text(widget.headers[i]),
                  ]),
                ),
            ],
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.sort_rounded, size: 18, color: AppColors.textSoft),
                const SizedBox(width: 8),
                Text(
                  active == null ? 'Sort' : 'Sort: ${widget.headers[active]}',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.text),
                ),
              ]),
            ),
          ),
          if (active != null) ...[
            const SizedBox(width: 8),
            IconButton(
              key: ValueKey('wms-phone-sort-dir-${s.ascending ? 'asc' : 'desc'}'),
              tooltip: s.ascending ? 'Ascending' : 'Descending',
              onPressed: () => widget.onSortChanged!(TableSort(column: active, ascending: !s.ascending)),
              icon: Icon(s.ascending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, size: 18),
            ),
          ],
        ],
      ),
    );
  }

  /// Phone layout: one card per row.
  Widget _phoneCards(int start, int end) {
    final rows = widget.rows;
    const titleCol = 0;
    final actionCols = [
      for (var c = 0; c < widget.headers.length; c++)
        if (_isActionsColumn(c)) c,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = start; r < end; r++) ...[
          if (r > start) const SizedBox(height: 10),
          _phoneCard(r, titleCol, actionCols, rows[r]),
        ],
      ],
    );
  }

  Widget _phoneCard(int r, int titleCol, List<int> actionCols, List<Widget> cells) {
    final tap = widget.onRowTap != null
        ? () => widget.onRowTap!(r)
        : widget.showRowDetails
            ? () => _showRowDetails(r)
            : null;
    final highlighted = r == widget.highlightRowIndex;
    return Material(
      key: ValueKey('wms-phone-row-$r'),
      color: highlighted ? AppColors.amberBg : AppColors.card,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: tap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: AppColors.border),
          ),
          child: CardDepth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DefaultTextStyle.merge(
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                        child: Align(alignment: Alignment.centerLeft, child: _cell(r, titleCol)),
                      ),
                    ),
                    if (tap != null) Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textFaint),
                  ],
                ),
                const SizedBox(height: 8),
                for (var c = 0; c < widget.headers.length && c < cells.length; c++)
                  if (c != titleCol && !actionCols.contains(c) && widget.headers[c].trim().toLowerCase() != 'details')
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 118,
                            child: Text(
                              widget.headers[c],
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: AppColors.textFaint),
                            ),
                          ),
                          Expanded(
                            child: DefaultTextStyle.merge(
                              style: const TextStyle(fontSize: 13.5),
                              child: Align(alignment: Alignment.centerLeft, child: cells[c]),
                            ),
                          ),
                        ],
                      ),
                    ),
                for (final c in actionCols)
                  if (c < cells.length)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Align(alignment: Alignment.centerRight, child: _cell(r, c)),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Details of one row: every column, label + full value. Plain text is
  /// shown in full (no ellipsis); badges, chips, links and buttons are shown
  /// as they are in the table. Row actions (edit, delete) stay in the table.
  void _showRowDetails(int r) {
    final cells = widget.rows[r];
    final title = widget.rowDetailsTitle?.call(r) ?? (cells.isEmpty ? null : _plainText(cells.first)) ?? 'Details';
    final entries = <(String, Widget)>[
      for (var c = 0; c < widget.headers.length && c < cells.length; c++)
        if (!_skipHeaders.contains(widget.headers[c].trim().toLowerCase()))
          (
            widget.headers[c],
            switch (_plainText(cells[c])) {
              final String t => SelectableText(t.trim().isEmpty ? '—' : t, style: const TextStyle(fontSize: 13.5)),
              null => Align(alignment: AlignmentDirectional.centerStart, child: cells[c]),
            },
          ),
    ];
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final phone = MediaQuery.sizeOf(ctx).width < 600;
        return Dialog(
          key: const ValueKey('wms-row-details'),
          insetPadding: EdgeInsets.symmetric(horizontal: phone ? 12 : 40, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640, maxHeight: 760),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 8, 14),
                child: Row(children: [
                  Expanded(
                    child: Text(title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                  IconButton(tooltip: 'Close', onPressed: () => Navigator.of(ctx).pop(), icon: const Icon(Icons.close, size: 19)),
                ]),
              ),
              const Divider(height: 1),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (final (label, value) in entries)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: phone
                            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textFaint)),
                                const SizedBox(height: 4),
                                value,
                              ])
                            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                SizedBox(
                                  width: 170,
                                  child: Text(label,
                                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textFaint)),
                                ),
                                Expanded(child: value),
                              ]),
                      ),
                  ]),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }

  static const _pageSizes = [10, 25, 50, 100];

  /// Page numbers to show: first, last, and a window around the current
  /// page, with null standing for an ellipsis gap.
  List<int?> _pageWindow() {
    final count = _pageCount;
    if (count <= 7) return [for (var i = 0; i < count; i++) i];
    final pages = <int?>[0];
    final from = (_page - 1).clamp(1, count - 2);
    final to = (_page + 1).clamp(1, count - 2);
    if (from > 1) pages.add(null);
    for (var i = from; i <= to; i++) {
      pages.add(i);
    }
    if (to < count - 2) pages.add(null);
    pages.add(count - 1);
    return pages;
  }

  Widget _pager(int start, int end) {
    final sizes = {..._pageSizes, if (widget.pageSize != null && widget.pageSize! > 0) widget.pageSize!}.toList()..sort();
    Widget pageButton(int i) {
      final current = i == _page;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: current ? AppColors.blue600 : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: current ? null : () => setState(() => _page = i),
            child: Container(
              constraints: const BoxConstraints(minWidth: 32),
              height: 32,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                '${i + 1}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: current ? FontWeight.w600 : FontWeight.w500,
                  color: current ? Colors.white : AppColors.textSoft,
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget arrow(IconData icon, String tip, VoidCallback? onTap) => IconButton(
          tooltip: tip,
          onPressed: onTap,
          icon: Icon(icon, size: 18),
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          padding: EdgeInsets.zero,
          style: IconButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: AppColors.border),
            ),
          ),
        );

    return Container(
      key: const ValueKey('wms-data-table-pager'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        runSpacing: 8,
        spacing: 16,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Showing ${start + 1}–$end of ${widget.rows.length}',
                style: TextStyle(fontSize: 13, color: AppColors.textSoft),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Rows per page', style: TextStyle(fontSize: 13, color: AppColors.textFaint)),
                  const SizedBox(width: 8),
                  PopupMenuButton<int>(
                    key: const ValueKey('wms-page-size'),
                    tooltip: 'Rows per page',
                    initialValue: _pageSize,
                    onSelected: (s) => setState(() {
                      // Keep the first visible row on screen.
                      final first = _page * _pageSize;
                      _userPageSize = s;
                      _page = first ~/ s;
                    }),
                    itemBuilder: (_) => [
                      for (final s in sizes)
                        PopupMenuItem(
                          value: s,
                          height: 36,
                          child: Row(children: [
                            SizedBox(
                              width: 22,
                              child: s == _pageSize
                                  ? const Icon(Icons.check_rounded, size: 16, color: AppColors.blue600)
                                  : null,
                            ),
                            Text('$s'),
                          ]),
                        ),
                    ],
                    child: Container(
                      height: 32,
                      padding: const EdgeInsets.only(left: 10, right: 4),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('$_pageSize', style: TextStyle(fontSize: 13, color: AppColors.text)),
                        Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.textFaint),
                      ]),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              arrow(Icons.chevron_left_rounded, 'Previous page', _page > 0 ? () => setState(() => _page--) : null),
              const SizedBox(width: 4),
              for (final p in _pageWindow())
                p == null
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text('…', style: TextStyle(color: AppColors.textFaint)),
                      )
                    : pageButton(p),
              const SizedBox(width: 4),
              arrow(
                Icons.chevron_right_rounded,
                'Next page',
                _page < _pageCount - 1 ? () => setState(() => _page++) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The table, plus -- while the page has scrolled its header out of view --
  /// the header labels pinned at the top of the visible area, at the real
  /// columns' positions, with a soft shadow under them.
  Widget _tableWithStickyHeader({required DataTable Function() buildTable, double minWidth = 0}) {
    final headingHeight = _headingHeight;
    final theme = DataTableTheme.of(context);
    final headingColor = theme.headingRowColor?.resolve(const <WidgetState>{}) ?? AppTheme.tableHeaderColor;
    final last = widget.headers.length - 1;
    return Stack(
      key: _tableKey,
      clipBehavior: Clip.hardEdge,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(minWidth: minWidth),
          child: buildTable(),
        ),
        ValueListenableBuilder<double>(
          valueListenable: _stickyOffset,
          builder: (context, offset, _) {
            if (offset <= 0 || _columns.length != widget.headers.length) return const SizedBox.shrink();
            return Positioned(
              top: offset,
              left: 0,
              right: 0,
              height: headingHeight,
              child: Container(
                key: const ValueKey('wms-sticky-header'),
                decoration: BoxDecoration(
                  color: headingColor,
                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3))],
                ),
                child: DefaultTextStyle.merge(
                  style: theme.headingTextStyle ?? TextStyle(color: AppColors.textSoft, fontWeight: FontWeight.w600),
                  child: Stack(children: [
                    for (var i = 0; i < _columns.length; i++)
                      Positioned(
                        left: _columns[i].$1,
                        width: _columns[i].$2,
                        top: 0,
                        bottom: 0,
                        child: Padding(
                          // Same padding DataTable gives a heading cell.
                          padding: EdgeInsetsDirectional.only(
                            start: i == 0 ? _horizontalMargin : _columnSpacing / 2,
                            end: i == last ? _horizontalMargin : _columnSpacing / 2,
                          ),
                          child: Align(
                            alignment: widget.numericCols.contains(i)
                                ? AlignmentDirectional.centerEnd
                                : AlignmentDirectional.centerStart,
                            child: _headerLabel(i),
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _wrap(Widget child) {
    // A table inside a card is a nested box: border only. On its own it is
    // a top-level card with the soft shadow.
    final nested = CardDepth.isNested(context);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(nested ? AppTheme.radiusMd : AppTheme.radius),
        boxShadow: nested ? null : AppTheme.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      // A card for its descendants: an empty state inside is not framed again.
      child: CardDepth(child: child),
    );
  }
}

/// One action collected from a row's icon buttons.
class _RowAction {
  const _RowAction({required this.label, required this.icon, required this.onPressed, required this.destructive});
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool destructive;
}

/// The row "more" menu: every action with its icon and label; destructive
/// ones (Delete / Remove / Reject...) in red, after a divider.
class _RowActionsMenu extends StatelessWidget {
  const _RowActionsMenu({required this.actions});
  final List<_RowAction> actions;

  @override
  Widget build(BuildContext context) {
    final normal = [for (final a in actions) if (!a.destructive) a];
    final danger = [for (final a in actions) if (a.destructive) a];
    final ordered = [...normal, ...danger];
    PopupMenuItem<int> item(int i) {
      final a = ordered[i];
      return PopupMenuItem<int>(
        value: i,
        enabled: a.onPressed != null,
        height: 40,
        child: Row(children: [
          Icon(a.icon ?? Icons.chevron_right_rounded, size: 18, color: a.destructive ? AppColors.red : AppColors.textSoft),
          const SizedBox(width: 10),
          Text(a.label, style: TextStyle(fontSize: 14, color: a.destructive ? AppColors.red : AppColors.text)),
        ]),
      );
    }

    return PopupMenuButton<int>(
      key: const ValueKey('wms-row-actions'),
      tooltip: 'Row actions',
      icon: Icon(Icons.more_horiz_rounded, size: 20, color: AppColors.textSoft),
      position: PopupMenuPosition.under,
      onSelected: (i) => ordered[i].onPressed?.call(),
      itemBuilder: (_) => [
        for (var i = 0; i < normal.length; i++) item(i),
        if (normal.isNotEmpty && danger.isNotEmpty) const PopupMenuDivider(height: 8),
        for (var i = normal.length; i < ordered.length; i++) item(i),
      ],
    );
  }
}
