import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';

/// Dark / light toggle (HRMS ThemeNotifier): flips AppColors.isDark and
/// repaints every mounted element in the same frame.
class ThemeNotifier extends Notifier<bool> {
  @override
  bool build() {
    AppColors.isDark = false;
    return false;
  }

  void toggle() {
    AppColors.isDark = !state;
    AppColors.themeSwitching = true;
    state = !state;
    _rebuildEverything();
  }

  static void _rebuildEverything() {
    final binding = WidgetsBinding.instance;
    void markAll(Element e) {
      e.markNeedsBuild();
      e.visitChildren(markAll);
    }

    binding.rootElement?.visitChildren(markAll);
    binding.addPostFrameCallback((_) => AppColors.themeSwitching = false);
    binding.scheduleFrame();
  }
}

final themeProvider = NotifierProvider<ThemeNotifier, bool>(ThemeNotifier.new);
