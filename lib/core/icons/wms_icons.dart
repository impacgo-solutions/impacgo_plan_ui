import 'package:flutter/material.dart';

/// Maps app.js's named inline-SVG ICONS{} set to Material equivalents. Icons
/// here are wayfinding/decoration, not functional logic, so a close Material
/// match is used rather than hand-tracing each SVG path — behavior parity
/// (what each icon accompanies/triggers) is preserved exactly; only the glyph
/// rendering technique differs.
class WmsIcons {
  WmsIcons._();

  static const Map<String, IconData> _map = {
    'grid': Icons.grid_view_outlined,
    'users': Icons.groups_outlined,
    'clock': Icons.access_time_outlined,
    'briefcase': Icons.work_outline,
    'folder': Icons.folder_outlined,
    'calendar': Icons.calendar_today_outlined,
    'dollar': Icons.attach_money,
    'heart': Icons.favorite_border,
    'target': Icons.track_changes_outlined,
    'userplus': Icons.person_add_alt_outlined,
    'book': Icons.menu_book_outlined,
    'monitor': Icons.desktop_windows_outlined,
    'file': Icons.description_outlined,
    'bars': Icons.bar_chart_outlined,
    'checksq': Icons.fact_check_outlined,
    'gear': Icons.settings_outlined,
    'search': Icons.search,
    'bell': Icons.notifications_outlined,
    'chevdown': Icons.keyboard_arrow_down,
    'logout': Icons.logout,
    'plus': Icons.add,
    'download': Icons.download_outlined,
    'filter': Icons.filter_list,
    'edit': Icons.edit_outlined,
    'trash': Icons.delete_outline,
    'eye': Icons.visibility_outlined,
    'check': Icons.check,
    'x': Icons.close,
    'pin': Icons.location_on_outlined,
    'phone': Icons.phone_outlined,
    'mail': Icons.mail_outline,
    'star': Icons.star_border,
    'layers': Icons.layers_outlined,
    'award': Icons.emoji_events_outlined,
    'shield': Icons.shield_outlined,
    'clipboard': Icons.assignment_outlined,
    'building': Icons.apartment_outlined,
    'more': Icons.more_horiz,
    'arrowleft': Icons.arrow_back,
    'upload': Icons.upload_outlined,
    'refresh': Icons.refresh,
    'alert': Icons.warning_amber_outlined,
    'plane': Icons.flight_outlined,
  };

  static IconData of(String name) => _map[name] ?? Icons.circle_outlined;

  /// Like [of], but null for an unknown/absent name so callers can pick
  /// their own fallback.
  static IconData? maybeOf(String? name) => name == null ? null : _map[name.trim()];
}
