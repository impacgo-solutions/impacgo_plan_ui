import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';

/// Ported 1:1 from app.js `badgeFor(status)` — exact status-string -> color-class
/// map. Unmapped statuses fall back to gray ('b-gray'), matching source.
class StatusBadge extends StatelessWidget {
  final String status;

  /// Display text when it differs from [status] (Form Configuration: an
  /// admin-renamed option). [status] still decides the colour.
  final String? label;
  const StatusBadge({super.key, required this.status, this.label});

  static const Map<String, String> _classMap = {
    'Approved': 'green',
    'Active': 'green',
    'Connected': 'green',
    'Verified': 'green',
    'On Time': 'green',
    'Present': 'green',
    'Early Check-In': 'green',
    'Off Shift': 'blue',
    'Completed': 'green',
    'Paid': 'green',
    'Generated': 'green',
    'Accepted': 'green',
    'Open': 'green',
    'Pending': 'amber',
    'Late Check-In': 'amber',
    'Draft': 'amber',
    'Scheduled': 'amber',
    'On Hold': 'amber',
    'Pending Approval': 'amber',
    'Sent Back': 'amber',
    'Missing Check-In': 'amber',
    'Missing Check-Out': 'amber',
    'In Progress': 'blue',
    'L1 Approved': 'blue',
    'Planning': 'blue',
    'Sent': 'blue',
    'Regularized': 'blue',
    'Rejected': 'red',
    // Withdrawn by the requester (WF-04) -- neutral, not an approver's 'no'.
    'Cancelled': 'gray',
    'Withdrawn': 'gray',
    'Optional': 'blue',
    'Withdrawal Pending': 'amber',
    'Withdrawal Approved': 'green',
    'Withdrawal Rejected': 'red',
    'Absent': 'red',
    'In Repair': 'red',
    'Probation': 'amber',
    'Submitted': 'blue',
    'Feedback Pending': 'amber',
    // Task review workflow (backend app/tasks.py).
    'Assigned': 'gray',
    'Submitted for Review': 'purple',
    'Changes Requested': 'amber',
    'Overdue': 'red',
    // Learning Documents upload history.
    'Uploaded': 'green',
    'Edited': 'blue',
    'File replaced': 'purple',
    'Deleted': 'red',
  };

  static Map<String, Color> get _fg => {
    'green': AppColors.green,
    'amber': AppColors.amber,
    'blue': AppColors.blue600,
    'red': AppColors.red,
    'gray': AppColors.textSoft,
    'purple': AppColors.purple,
  };
  static Map<String, Color> get _bg => {
    'green': AppColors.greenBg,
    'amber': AppColors.amberBg,
    'blue': AppColors.blue50,
    'red': AppColors.redBg,
    'gray': AppColors.bg,
    'purple': AppColors.purpleBg,
  };

  static String _norm(String v) => v.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), ' ');

  /// Case / underscore-insensitive view of [_classMap], so the backend's raw
  /// `active` / `in_progress` / `PENDING` get the same colour as `Active` /
  /// `In Progress` / `Pending`.
  static final Map<String, String> _normMap = {for (final e in _classMap.entries) _norm(e.key): e.value};

  @override
  Widget build(BuildContext context) {
    final known = _classMap.containsKey(status);
    final cls = _classMap[status] ?? _normMap[_norm(status)] ?? 'gray';
    // Display: exact known labels unchanged; raw enum-style values
    // ("active", "in_progress") shown as proper labels.
    final label = this.label ?? (known ? status : displayLabel(status));
    final fg = _fg[cls]!;
    final bg = _bg[cls]!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: TextStyle(
                color: fg,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
