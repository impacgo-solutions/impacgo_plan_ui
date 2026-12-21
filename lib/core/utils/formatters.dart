import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Mirrors app.js `fmtINR`: '₹' + Number(n).toLocaleString('en-IN')
/// ₹1,23,456.50 -- always two decimals (money amounts in tables).
String fmtINR2(num n) => '₹${NumberFormat('#,##,##0.00', 'en_IN').format(n)}';

String fmtINR(num n) {
  final formatter = NumberFormat.decimalPattern('en_IN');
  return '₹${formatter.format(n)}';
}

/// Mirrors app.js `initials(name)`: first letter of first two words, uppercased.
String initials(String name) {
  final parts = name.split(' ').where((p) => p.isNotEmpty).toList();
  return parts.take(2).map((p) => p[0]).join().toUpperCase();
}

/// Parses a display string like '92%' into a 0..1 fraction for progress bars.
double parsePercent(String s) {
  final n = double.tryParse(s.replaceAll('%', '').trim()) ?? 0;
  return n / 100;
}

/// A money amount the user typed ("4500", "4,500.50", "₹ 1200"), or null
/// when it isn't a finite number greater than zero -- so a typo is a
/// validation error instead of silently becoming a ₹0 claim.
double? parsePositiveAmount(String raw) {
  final cleaned = raw.replaceAll(RegExp(r'[₹,\s]'), '');
  final n = double.tryParse(cleaned);
  if (n == null || !n.isFinite || n <= 0) return null;
  return n;
}

/// Auto-capitalises the first letter of each word as the user types (e.g.
/// "senior engineer" → "Senior Engineer"), without touching any other
/// character. Apply to any [TextField] that stores a name, title, or
/// word-based value. Do NOT apply to emails, passwords, codes, dates, or
/// numeric fields.
///
/// Deliberately does NOT force the rest of each word to lowercase -- an
/// earlier version did, which silently mangled every legitimate mixed-case
/// or all-caps value a real HR system has to accept as free text: legal
/// names ("McDonald", "O'Brien", "DeSilva", "van der Berg"), qualifications
/// and institutes ("MIT", "IIT Bombay"), and skills/certifications ("AWS",
/// "PMP", "SQL"). Forcing "QA" -> "Qa" as someone types a department or
/// candidate name is exactly that bug. Only capitalizing what the user
/// hasn't already cased themselves keeps the "don't let a name start
/// lowercase" convenience without discarding case they typed on purpose.
class TitleCaseFormatter extends TextInputFormatter {
  const TitleCaseFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;

    final buffer = StringBuffer();
    bool capitalizeNext = true;
    for (int i = 0; i < text.length; i++) {
      final ch = text[i];
      if (ch == ' ') {
        capitalizeNext = true;
        buffer.write(ch);
      } else if (capitalizeNext) {
        buffer.write(ch.toUpperCase());
        capitalizeNext = false;
      } else {
        buffer.write(ch);
      }
    }

    return newValue.copyWith(text: buffer.toString());
  }
}

/// Display label for enum-like values the backend returns in mixed casing
/// (e.g. `full_time` / `Full-time`, `active` / `Active`) so the same value
/// always reads -- and badges -- the same (UI-03). Only changes how a value
/// is shown, never what is stored. Values that already contain an
/// uppercase letter and no underscore (e.g. designations, "In Progress")
/// are returned unchanged.
String displayLabel(String raw) {
  final value = raw.trim();
  if (value.isEmpty || value == '—') return value;
  final key = value.toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '_');
  const known = {
    'full_time': 'Full-time',
    'fulltime': 'Full-time',
    'part_time': 'Part-time',
    'parttime': 'Part-time',
    'contract': 'Contract',
    'contractor': 'Contractor',
    'freelancer': 'Freelancer',
    'freelance': 'Freelancer',
    'intern': 'Intern',
    'internship': 'Intern',
    'consultant': 'Consultant',
    'active': 'Active',
    'inactive': 'Inactive',
    'probation': 'Probation',
    'on_probation': 'Probation',
    'on_leave': 'On Leave',
    'notice_period': 'Notice Period',
    'resigned': 'Resigned',
    'terminated': 'Terminated',
    'exited': 'Exited',
    'wfo': 'WFO',
    'wfh': 'WFH',
    'hybrid': 'Hybrid',
    'remote': 'Remote',
    'onsite': 'Onsite',
    'on_site': 'Onsite',
  };
  final mapped = known[key];
  if (mapped != null) return mapped;
  final hasUpper = value.contains(RegExp(r'[A-Z]'));
  if (hasUpper && !value.contains('_')) return value;
  return value
      .split(RegExp(r'[\s_]+'))
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
      .join(' ');
}

// ── App-wide display formats (one standard everywhere) ────────────────────
//
// Dates:     03 Oct 2026            fmtDate
// Date+time: 03 Oct 2026, 10:30 AM  fmtDateTime
// Time:      10:30 AM               fmtTime
// Money:     ₹1,23,456  /  ₹1,23,456.50 (decimals: 2)   fmtINR / fmtMoney
// Sizes:     512 B · 14.2 KB · 3.1 MB                    fmtFileSize
//
// Every helper accepts a DateTime or an API string (ISO "2026-10-03",
// "2026-10-03T10:30:00Z", or the legacy "03-10-2026"), returns '—' for
// null/blank/unparseable input, and shows times in the viewer's local zone.

/// Parses what the API / older code hands around into a local DateTime.
DateTime? parseAnyDate(Object? value) {
  if (value == null) return null;
  if (value is DateTime) return value.toLocal();
  final s = value.toString().trim();
  if (s.isEmpty || s == '—') return null;
  final iso = DateTime.tryParse(s);
  if (iso != null) {
    // A bare date ("2026-10-03") is a calendar date, not an instant.
    return s.length <= 10 ? iso : iso.toLocal();
  }
  final dmy = RegExp(r'^(\d{1,2})[-/](\d{1,2})[-/](\d{4})$').firstMatch(s);
  if (dmy != null) {
    return DateTime(int.parse(dmy.group(3)!), int.parse(dmy.group(2)!), int.parse(dmy.group(1)!));
  }
  return null;
}

String fmtDate(Object? value) {
  final d = parseAnyDate(value);
  return d == null ? '—' : DateFormat('dd MMM yyyy').format(d);
}

String fmtDateTime(Object? value) {
  final d = parseAnyDate(value);
  return d == null ? '—' : DateFormat('dd MMM yyyy, hh:mm a').format(d);
}

String fmtTime(Object? value) {
  final d = parseAnyDate(value);
  return d == null ? '—' : DateFormat('hh:mm a').format(d);
}

/// ISO calendar date for API payloads ("2026-10-03") -- not for display.
String apiDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// Indian-grouped rupees; [decimals] 0 (default, like [fmtINR]) or 2 for
/// paise-exact amounts (payslips, reimbursements, settlements).
String fmtMoney(num? n, {int decimals = 0}) {
  if (n == null) return '—';
  final f = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: decimals);
  return f.format(n);
}

String fmtFileSize(int? bytes) {
  if (bytes == null || bytes < 0) return '—';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

/// "PRJ-0001 · Impacgo HRMS" -- a record's ID in front of its name, the
/// same way everywhere (pickers, tables, approvals). Just [name] when the
/// record has no ID (older data or an older server).
String withId(String? id, String name) {
  final v = id?.trim() ?? '';
  return v.isEmpty || v == '—' ? name : '$v · $name';
}
