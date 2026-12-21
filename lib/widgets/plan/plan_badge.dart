import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Same pill as HRMS's StatusBadge (dot + label, 11.5/700) with a colour
/// map for the planning vocabulary (Planned, Firmed, Released, Overloaded,
/// Dead Letter...). Unknown words fall back to grey, like the original.
class PlanBadge extends StatelessWidget {
  final String status;
  final String? label;
  const PlanBadge(this.status, {super.key, this.label});

  static const _green = {
    'approved', 'active', 'completed', 'success', 'released', 'resolved', 'confirmed', 'on target',
    'covered', 'normal', 'healthy', 'adequate', 'preferred', 'on track', 'matched', 'firmed', 'open',
    'purchase raised', 'good', 'connected', 'received', 'in sync', 'sent', 'done', 'low', 'yes', 'available',
    'ready', 'converted', 'netted', 'within limit', 'accepted', 'read',
  };
  static const _amber = {
    'pending approval', 'pending', 'draft', 'scheduled', 'near capacity', 'retry pending', 'review',
    'low stock', 'delayed', 'partially received', 'paused', 'suggested', 'simulated', 'under review',
    'standard', 'medium', 'planned', 'understaffed', 'exception', 'overstock', 'forecast only', 'reorder',
    'submitted', 'requested', 'expiring', 'near limit', 'unread', 'tentative',
  };
  static const _blue = {'in progress', 'processing', 'running', 'inbound', 'outbound', 'info', 'excess', 'dispatched', 'frozen'};
  static const _red = {
    'rejected', 'failed', 'dead letter', 'overloaded', 'overload', 'short', 'stockout', 'critical',
    'high', 'escalated', 'overdue', 'error', 'reconciliation required',
    'no', 'blocked', 'missing', 'late', 'over limit', 'expired',
  };
  static const _purple = {'consumed'};

  static String kind(String s) {
    final k = s.trim().toLowerCase();
    if (_green.contains(k)) return 'green';
    if (_amber.contains(k)) return 'amber';
    if (_blue.contains(k)) return 'blue';
    if (_red.contains(k)) return 'red';
    if (_purple.contains(k)) return 'purple';
    return 'gray';
  }

  @override
  Widget build(BuildContext context) {
    final cls = kind(status);
    final fg = switch (cls) {
      'green' => AppColors.green,
      'amber' => AppColors.amber,
      'blue' => AppColors.blue600,
      'red' => AppColors.red,
      'purple' => AppColors.purple,
      _ => AppColors.textSoft,
    };
    final bg = switch (cls) {
      'green' => AppColors.greenBg,
      'amber' => AppColors.amberBg,
      'blue' => AppColors.blue50,
      'red' => AppColors.redBg,
      'purple' => AppColors.purpleBg,
      _ => AppColors.bg,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label ?? status,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: TextStyle(color: fg, fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
