import '../../core/utils/formatters.dart';

/// Column sort state for a [WmsDataTable]: which column and which way.
///
/// A header tap cycles ascending -> descending -> back to the table's
/// default order ([TableSort.none]), so "default sorting" is always one
/// tap away and needs no separate reset control.
class TableSort {
  final int? column;
  final bool ascending;

  const TableSort({this.column, this.ascending = true});

  static const none = TableSort();

  bool get isActive => column != null;

  /// The state after tapping [col]'s header.
  TableSort tap(int col) {
    if (column != col) return TableSort(column: col, ascending: true);
    if (ascending) return TableSort(column: col, ascending: false);
    return none;
  }

  @override
  bool operator ==(Object other) =>
      other is TableSort && other.column == column && other.ascending == ascending;

  @override
  int get hashCode => Object.hash(column, ascending);

  @override
  String toString() => isActive ? 'TableSort($column, ${ascending ? 'asc' : 'desc'})' : 'TableSort.none';
}

/// [rows] ordered by [sort] -- a stable sort (equal values keep their
/// original relative order, i.e. the table's default order) on the key
/// [keys] gives for the sorted column. Rows whose key is null (no value:
/// "—", blank, not set) always go last, in both directions. Returns [rows]
/// unchanged when the sort is inactive or the column has no key.
///
/// Keys may be any of: [String] (case-insensitive, numbers inside compared
/// by value, so "EMP-2" < "EMP-10"), [num], [DateTime], [Duration] or
/// [bool]. Use the `sort*` helpers below to turn display text into these.
List<T> sortRows<T>(
  List<T> rows,
  TableSort sort,
  Map<int, Object? Function(T row)> keys,
) {
  final column = sort.column;
  final key = column == null ? null : keys[column];
  if (key == null || rows.length < 2) return rows;
  final indexed = [for (var i = 0; i < rows.length; i++) (i, rows[i], key(rows[i]))];
  indexed.sort((x, y) {
    final a = x.$3, b = y.$3;
    if (a == null || b == null) {
      if (a == null && b == null) return x.$1.compareTo(y.$1);
      return a == null ? 1 : -1;
    }
    var c = compareSortValues(a, b);
    if (!sort.ascending) c = -c;
    return c != 0 ? c : x.$1.compareTo(y.$1);
  });
  return [for (final e in indexed) e.$2];
}

/// Orders two non-null sort keys of the same kind (see [sortRows]).
int compareSortValues(Object a, Object b) {
  if (a is num && b is num) return a.compareTo(b);
  if (a is DateTime && b is DateTime) return a.compareTo(b);
  if (a is Duration && b is Duration) return a.compareTo(b);
  if (a is bool && b is bool) return a == b ? 0 : (a ? 1 : -1);
  return compareNaturalText(a.toString(), b.toString());
}

final _chunk = RegExp(r'\d+|\D+');

/// Case-insensitive text order in which runs of digits compare by value
/// ("Shift 2" < "Shift 10", "EMP-0009" < "EMP-0010").
int compareNaturalText(String a, String b) {
  final x = _chunk.allMatches(a.toLowerCase()).map((m) => m[0]!).toList();
  final y = _chunk.allMatches(b.toLowerCase()).map((m) => m[0]!).toList();
  for (var i = 0; i < x.length && i < y.length; i++) {
    final p = x[i], q = y[i];
    final pn = int.tryParse(p), qn = int.tryParse(q);
    final c = (pn != null && qn != null)
        ? (pn != qn ? pn.compareTo(qn) : p.length.compareTo(q.length))
        : p.compareTo(q);
    if (c != 0) return c;
  }
  return x.length.compareTo(y.length);
}

bool _isBlank(String? s) {
  final t = s?.trim() ?? '';
  return t.isEmpty || t == '—' || t == '-' || t == '–' || t.toLowerCase() == 'not set';
}

/// Text key: null for an empty cell ("—", blank, "Not set").
String? sortText(String? s) => _isBlank(s) ? null : s!.trim();

/// Date key from any date the app displays or receives (ISO or formatted).
DateTime? sortDate(String? s) => _isBlank(s) ? null : parseAnyDate(s!.trim());

final _clock = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?\s*([AaPp][Mm])?');

/// Minutes after midnight of a clock time: "09:30 AM", "9:30 pm", "21:30",
/// "21:30:00". Reads the first time in the text ("21:00 – 23:00" -> 21:00).
int? sortTimeOfDay(String? s) {
  if (_isBlank(s)) return null;
  final m = _clock.firstMatch(s!.trim());
  if (m == null) return null;
  var h = int.parse(m[1]!);
  final min = int.parse(m[2]!);
  final ampm = m[3]?.toLowerCase();
  if (ampm == 'pm' && h < 12) h += 12;
  if (ampm == 'am' && h == 12) h = 0;
  return h * 60 + min;
}

final _hhmm = RegExp(r'^(\d+):(\d{2})$');
final _hours = RegExp(r'(\d+(?:\.\d+)?)\s*(?:h|hr|hrs|hour|hours)\b');
final _minutes = RegExp(r'(\d+(?:\.\d+)?)\s*(?:m|min|mins|minute|minutes)\b');

/// Minutes in a duration as the app displays it: "7:30", "2.5h", "1h 15m",
/// "45 min", "8h". Null for an empty cell.
double? sortDuration(String? s) {
  if (_isBlank(s)) return null;
  final t = s!.trim().toLowerCase();
  final hm = _hhmm.firstMatch(t);
  if (hm != null) return int.parse(hm[1]!) * 60 + double.parse(hm[2]!);
  final h = _hours.firstMatch(t);
  final m = _minutes.firstMatch(t);
  if (h == null && m == null) {
    final n = double.tryParse(t);
    return n == null ? null : n * 60;
  }
  return (h == null ? 0 : double.parse(h[1]!) * 60) + (m == null ? 0 : double.parse(m[1]!));
}
