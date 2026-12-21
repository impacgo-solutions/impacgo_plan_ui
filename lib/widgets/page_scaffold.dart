import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/breakpoints.dart';

/// Scrollable page body: padding on the 8 px grid and, on very wide
/// monitors, content capped at [AppTheme.maxContentWidth] and centred.
class PageScaffold extends StatelessWidget {
  final Widget child;
  const PageScaffold({super.key, required this.child});

  static EdgeInsets paddingFor(BuildContext context) {
    if (context.isPhone) return const EdgeInsets.fromLTRB(16, 16, 16, 40);
    if (context.isTablet) return const EdgeInsets.fromLTRB(24, 24, 24, 48);
    return const EdgeInsets.fromLTRB(32, 24, 32, 64);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: paddingFor(context),
      // Full width up to the cap (never narrower, so pages whose column
      // isn't stretched keep their left alignment), centred beyond it.
      child: LayoutBuilder(
        builder: (context, c) => Center(
          child: SizedBox(
            width: c.maxWidth.isFinite && c.maxWidth < AppTheme.maxContentWidth ? c.maxWidth : AppTheme.maxContentWidth,
            child: child,
          ),
        ),
      ),
    );
  }
}
