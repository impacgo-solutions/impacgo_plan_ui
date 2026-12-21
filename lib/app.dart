import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'providers/plan_providers.dart';
import 'providers/theme_notifier.dart';
import 'screens/auth/login_screen.dart';
import 'shell/app_shell.dart';
import 'widgets/toast/toast_host.dart';

class PlanApp extends ConsumerWidget {
  const PlanApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(themeProvider); // rebuild MaterialApp.theme on toggle
    final signedIn = ref.watch(planStoreProvider.select((s) => s.signedIn));
    return MaterialApp(
      title: 'Impacgo Plan',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.current,
      themeAnimationDuration: Duration.zero,
      builder: (context, child) => ToastHost(child: child ?? const SizedBox.shrink()),
      home: signedIn ? const AppShell() : const LoginScreen(),
    );
  }
}
