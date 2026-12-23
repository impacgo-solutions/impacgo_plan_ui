import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/portal_nav_stub.dart' if (dart.library.js_interop) '../core/utils/portal_nav_web.dart';

/// The ERP portal's module launcher, as in HRMS. Override with
/// `--dart-define=PORTAL_HOME_URL=...`.
const String kPortalHomeUrl = String.fromEnvironment('PORTAL_HOME_URL', defaultValue: 'https://erp.impacgo.com/#/modules');

/// "Back to portal", the same control HRMS has at the left of its top bar.
class PortalBackButton extends StatelessWidget {
  const PortalBackButton({super.key, this.compact = false});

  /// Icon only (narrow layouts).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Back to ERP portal',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('portalBackButton'),
          borderRadius: BorderRadius.circular(10),
          // Release builds only, so a developer is never sent to production by accident.
          onTap: () {
            if (kReleaseMode) navigateTo(kPortalHomeUrl);
          },
          child: Container(
            height: 40,
            padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 14),
            decoration: BoxDecoration(
              color: AppColors.card,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.arrow_back_rounded, size: 18, color: AppColors.text),
                if (!compact) ...[
                  const SizedBox(width: 8),
                  Text('Portal', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.text)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
