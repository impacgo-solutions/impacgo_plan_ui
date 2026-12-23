import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/plan_providers.dart';
import '../../widgets/toast/toast_service.dart';
import '../../providers/theme_notifier.dart';
import '../../widgets/app_logo.dart';

/// Sign-in laid out like the central Impacgo ERP page that HRMS uses. It is
/// still a demo: real single sign-on needs a client registration on the ERP
/// identity server.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _obscure = true;
  bool _submitting = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    TextInput.finishAutofillContext();
    final error = ref.read(planStoreProvider).signIn(_email.text);
    if (error != null) {
      setState(() => _submitting = false);
      ToastService.error(context, error);
    }
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.text)),
      );

  @override
  Widget build(BuildContext context) {
    ref.watch(themeProvider);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          const Positioned.fill(child: IgnorePointer(child: _GeometricBackdrop())),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: IconButton(
                  tooltip: AppColors.isDark ? 'Switch to light mode' : 'Switch to dark mode',
                  icon: Icon(AppColors.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, color: AppColors.textSoft),
                  onPressed: () => ref.read(themeProvider.notifier).toggle(),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 56, 16, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(32, 36, 32, 32),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: _form(),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text('\u00a9 ${DateTime.now().year} Impacgo. All rights reserved.', style: TextStyle(fontSize: 12.5, color: AppColors.textFaint)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _form() {
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              const AppLogo(size: 44, borderRadius: 11),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Impacgo ERP', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text)),
                  Text('Enterprise suite', style: TextStyle(fontSize: 12.5, color: AppColors.textSoft)),
                ]),
              ),
            ]),
            const SizedBox(height: 32),
            Text('Sign in', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w600, letterSpacing: -0.6, color: AppColors.text)),
            const SizedBox(height: 4),
            Text('to access Impacgo ERP', style: TextStyle(fontSize: 15, color: AppColors.textSoft)),
            const SizedBox(height: 28),
            _label('Email'),
            TextFormField(
              key: const Key('email'),
              controller: _email,
              autofillHints: const [AutofillHints.email],
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
              validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim()) ? null : 'Enter a valid email address',
            ),
            const SizedBox(height: 18),
            _label('Password'),
            TextFormField(
              key: const Key('password'),
              controller: _password,
              focusNode: _passwordFocus,
              obscureText: _obscure,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
              decoration: InputDecoration(
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 19),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            ),
            const SizedBox(height: 26),
            SizedBox(
              height: 46,
              child: ElevatedButton(onPressed: _submitting ? null : _submit, child: Text(_submitting ? 'Signing in\u2026' : 'Sign in')),
            ),
            const SizedBox(height: 22),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.support_agent_rounded, size: 17, color: AppColors.textFaint),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Trouble signing in? Contact your administrator to reset your access.', style: TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.textSoft)),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _GeometricBackdrop extends StatelessWidget {
  const _GeometricBackdrop();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ShardPainter(
        base: AppColors.isDark ? AppColors.bg : const Color(0xFFF1F2F5),
        light: AppColors.isDark ? Colors.white.withValues(alpha: 0.025) : Colors.white.withValues(alpha: 0.75),
        shade: AppColors.isDark ? Colors.black.withValues(alpha: 0.12) : const Color(0xFFE6E8EE).withValues(alpha: 0.6),
      ),
    );
  }
}

class _ShardPainter extends CustomPainter {
  _ShardPainter({required this.base, required this.light, required this.shade});
  final Color base;
  final Color light;
  final Color shade;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = base);
    Path poly(List<Offset> pts) => Path()..addPolygon(pts, true);
    final lightPaint = Paint()..color = light;
    final shadePaint = Paint()..color = shade;
    // Top-left plane.
    canvas.drawPath(poly([Offset(0, 0), Offset(w * 0.34, 0), Offset(0, h * 0.62)]), lightPaint);
    // Top-right fold.
    canvas.drawPath(poly([Offset(w * 0.58, 0), Offset(w, 0), Offset(w, h * 0.42)]), lightPaint);
    canvas.drawPath(poly([Offset(w * 0.78, 0), Offset(w, 0), Offset(w, h * 0.18)]), shadePaint);
    // Bottom-left shade.
    canvas.drawPath(poly([Offset(0, h * 0.7), Offset(w * 0.3, h), Offset(0, h)]), shadePaint);
    // Bottom-right plane.
    canvas.drawPath(poly([Offset(w * 0.46, h), Offset(w, h * 0.6), Offset(w, h)]), lightPaint);
  }

  @override
  bool shouldRepaint(_ShardPainter old) => old.base != base || old.light != light || old.shade != shade;
}
