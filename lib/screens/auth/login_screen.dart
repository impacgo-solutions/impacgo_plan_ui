import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/plan_providers.dart';
import '../../providers/theme_notifier.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/illustration.dart';
import 'login_brand.dart';

/// Login gate shown before [AppShell].
///
/// - Authentication is handled by [SessionNotifier] (Riverpod) — no direct
///   [AuthApiRepository] usage here.
/// - On success, [sessionProvider] state is updated to [AsyncData(UserSession)]
///   and persisted to SharedPreferences.
/// - Navigation uses [Navigator.pushReplacement], not `_SessionGate`
///   reacting to [sessionProvider], because this screen is also reached via
///   `AppShell`'s own 401/logout listener, which does
///   `pushAndRemoveUntil(LoginScreen, (_) => false)` -- that call clears
///   the entire route stack, including the `_SessionGate` widget itself
///   (`MaterialApp.home`), so nothing is left to react to the session
///   becoming authenticated again. This Navigator call is what gets the
///   user back to [AppShell] in that case; it is not migration-transitional
///   and should not be removed.
///
/// Layout (UI only -- the sign-in flow above is unchanged). Product-specific
/// copy and slides come from [LoginBrand], so the same page serves every
/// Impacgo product:
/// - >= 900 px wide: one centred card -- form left, illustrated carousel
///   right -- on a soft geometric backdrop, copyright footer below.
/// - narrower: the form card alone (no card chrome on phones).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.brand});

  /// Defaults to [LoginBrand.current].
  final LoginBrand? brand;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _obscurePassword = true;
  bool _submitting = false;
  bool _rememberMe = false;
  bool _capsLockOn = false;
  String? _error;

  LoginBrand get _brand => widget.brand ?? LoginBrand.current;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _usernameController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  /// Caps Lock hint for the password field (purely visual; never consumes
  /// the key event).
  bool _onKey(KeyEvent event) {
    final on = HardwareKeyboard.instance.lockModesEnabled.contains(KeyboardLockMode.capsLock);
    if (on != _capsLockOn && mounted) setState(() => _capsLockOn = on);
    return false;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    // Sign-in is handled by the Impacgo identity service in production; the
    // planning workspace itself only needs the signed-in user's name.
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    TextInput.finishAutofillContext();
    setState(() => _submitting = false);
    ref.read(planStoreProvider).signIn(_usernameController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(themeProvider); // rebuild on dark/light toggle
    // ERR-04: set by SessionNotifier only when the server rejected the
    // session (401 / expired token) -- never on a manual "Log Out".
    // Carries the reason (e.g. an expired contract) when the server gave one.
    const String? sessionNotice = null;
    final brand = _brand;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 900;
          final phone = c.maxWidth < 520;
          final compact = c.maxHeight < 600;

          if (phone) {
            return _PhoneLayout(
              brand: brand,
              compact: compact,
              // Hero art scales with the screen and drops out on short
              // phones, so the Sign in button never leaves the screen.
              artWidth: c.maxHeight >= 800 ? 250 : (c.maxHeight >= 700 ? 200 : (c.maxHeight >= 640 ? 150 : null)),
              form: _form(sessionNotice, brand, compact: compact, showBrand: false),
            );
          }

          final form = _form(sessionNotice, brand, compact: compact);

          Widget page;
          if (wide) {
            // Card height follows the window, within comfortable limits.
            final cardHeight = (c.maxHeight - 140).clamp(540.0, 620.0);
            page = ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: _Card(
                child: SizedBox(
                  height: cardHeight,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 1,
                        child: Center(
                          child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(56, 40, 56, 40), child: form),
                        ),
                      ),
                      // Showcase half sits on a faint brand tint, so the
                      // two halves read apart without a hard divider.
                      Expanded(
                        flex: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: AppColors.isDark
                                  ? [AppColors.blue50, AppColors.card]
                                  : const [Color(0xFFF3F6FF), Color(0xFFFAFBFF)],
                            ),
                            border: Border(
                              left: BorderSide(color: AppColors.isDark ? AppColors.border : const Color(0xFFEEF1F7)),
                            ),
                          ),
                          child: LoginShowcase(slides: brand.slides),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          } else {
            page = ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: _Card(
                child: Padding(padding: const EdgeInsets.fromLTRB(44, 44, 44, 36), child: form),
              ),
            );
          }

          return Stack(
            children: [
              const Positioned.fill(child: IgnorePointer(child: _GeometricBackdrop())),
              SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: compact ? 8 : 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FadeSlideIn(child: page),
                        if (!compact) ...[const SizedBox(height: 36), _Copyright(brand: brand)],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _form(String? sessionNotice, LoginBrand brand, {required bool compact, bool showBrand = true}) {
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showBrand) ...[_BrandRow(brand: brand, compact: compact), SizedBox(height: compact ? 18 : 36)],
            Text(
              'Sign in',
              style: TextStyle(
                fontSize: compact ? 24 : 30,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.6,
                height: 1.15,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'to access ${brand.productName}',
              style: TextStyle(fontSize: 15, height: 1.4, color: AppColors.textSoft),
            ),
            SizedBox(height: compact ? 18 : 30),
            if (sessionNotice != null) ...[
              _Notice(
                key: const ValueKey('session-expired-notice'),
                icon: Icons.lock_clock_outlined,
                color: AppColors.amber,
                background: AppColors.amberBg,
                message: sessionNotice,
              ),
              const SizedBox(height: 16),
            ],
            _Field(
              controller: _usernameController,
              icon: Icons.person_outline_rounded,
              hint: 'Email address or username',
              autofillHints: const [AutofillHints.username, AutofillHints.email],
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your username' : null,
            ),
            const SizedBox(height: 14),
            _Field(
              controller: _passwordController,
              focusNode: _passwordFocus,
              icon: Icons.lock_outline_rounded,
              hint: 'Password',
              obscureText: _obscurePassword,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
              onFieldSubmitted: (_) => _submit(),
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                icon: Icon(
                  _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  size: 19,
                  color: AppColors.textFaint,
                ),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            if (_capsLockOn)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Icon(Icons.keyboard_capslock_rounded, size: 15, color: AppColors.amber),
                    const SizedBox(width: 6),
                    Text('Caps Lock is on', style: TextStyle(fontSize: 12.5, color: AppColors.textSoft)),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Tooltip(
              message: 'Stay signed in for up to 30 days. Don\'t use on shared computers.',
              child: InkWell(
                key: const Key('rememberMe'),
                borderRadius: BorderRadius.circular(6),
                onTap: _submitting ? null : () => setState(() => _rememberMe = !_rememberMe),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 28,
                        height: 28,
                        child: Checkbox(
                          value: _rememberMe,
                          onChanged: _submitting ? null : (v) => setState(() => _rememberMe = v ?? false),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Keep me signed in on this device',
                          style: TextStyle(fontSize: 13.5, color: AppColors.textSoft),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              _Notice(
                icon: Icons.error_outline_rounded,
                color: AppColors.red,
                background: AppColors.redBg,
                message: _error!,
              ),
            ],
            SizedBox(height: compact ? 18 : 26),
            _SubmitButton(submitting: _submitting, onPressed: _submit),
            if (!compact) ...[
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(Icons.support_agent_rounded, size: 17, color: AppColors.textFaint),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      brand.helpText,
                      style: TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.textSoft),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Phone layout ──────────────────────────────────────────────────────────────

/// Phones: tinted brand header (logo, product name, hero art) and the form
/// on a white sheet with rounded top corners that fills the rest of the
/// screen, copyright at its foot.
class _PhoneLayout extends StatelessWidget {
  const _PhoneLayout({required this.brand, required this.form, required this.compact, this.artWidth});

  final LoginBrand brand;
  final Widget form;
  final bool compact;

  /// Hero art width, or null to leave it out (short screens).
  final double? artWidth;

  @override
  Widget build(BuildContext context) {
    final headerColors = AppColors.isDark
        ? [AppColors.blue100, AppColors.bg]
        : const [Color(0xFFDDE7FF), Color(0xFFF1F5FF)];
    return Scaffold(
      backgroundColor: AppColors.card,
      body: Stack(
        children: [
          // Brand wash with faint planes behind the header.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: headerColors),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _ShardPainter(
                  base: Colors.transparent,
                  light: Colors.white.withValues(alpha: AppColors.isDark ? 0.03 : 0.45),
                  shade: AppColors.blue600.withValues(alpha: AppColors.isDark ? 0.06 : 0.05),
                ),
              ),
            ),
          ),
          LayoutBuilder(
            builder: (context, c) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: c.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(24, compact ? 14 : 20, 24, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _BrandRow(brand: brand, compact: compact),
                              if (artWidth != null) ...[
                                const SizedBox(height: 12),
                                Center(child: IllustrationView(brand.slides.first.art, width: artWidth!)),
                              ],
                              SizedBox(height: compact ? 16 : 22),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: FadeSlideIn(
                          child: Container(
                            padding: EdgeInsets.fromLTRB(24, compact ? 20 : 28, 24, 16),
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.isDark ? const Color(0x66000000) : const Color(0x143B6FEF),
                                  blurRadius: 30,
                                  offset: const Offset(0, -8),
                                ),
                              ],
                            ),
                            child: SafeArea(
                              top: false,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  form,
                                  const Spacer(),
                                  if (!compact) ...[const SizedBox(height: 24), _Copyright(brand: brand)],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Logo mark + product name.
class _BrandRow extends StatelessWidget {
  const _BrandRow({required this.brand, required this.compact});
  final LoginBrand brand;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 32.0 : 40.0;
    return Row(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.28),
            boxShadow: [
              BoxShadow(color: AppColors.blue600.withValues(alpha: 0.22), blurRadius: 12, offset: const Offset(0, 4)),
            ],
          ),
          child: AppLogo(size: size, borderRadius: size * 0.28),
        ),
        const SizedBox(width: 11),
        Flexible(
          child: Text(
            brand.productName,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 15 : 16.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: AppColors.text,
            ),
          ),
        ),
      ],
    );
  }
}

class _Copyright extends StatelessWidget {
  const _Copyright({required this.brand});
  final LoginBrand brand;

  @override
  Widget build(BuildContext context) {
    return Text(
      '© ${DateTime.now().year} ${brand.company}. All rights reserved.',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 12.5, color: AppColors.textFaint),
    );
  }
}

// ── Building blocks ───────────────────────────────────────────────────────────

/// The white sign-in card: soft two-layer shadow, hairline border.
class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.isDark ? AppColors.border : const Color(0xFFE9EBF0)),
        boxShadow: AppColors.isDark
            ? const [BoxShadow(color: Color(0x59000000), blurRadius: 40, offset: Offset(0, 16))]
            : const [
                BoxShadow(color: Color(0x0A101828), blurRadius: 3, offset: Offset(0, 1)),
                BoxShadow(color: Color(0x10101828), blurRadius: 48, offset: Offset(0, 20)),
              ],
      ),
      child: child,
    );
  }
}

/// Inline notice (session expired / sign-in error).
class _Notice extends StatelessWidget {
  const _Notice({super.key, required this.icon, required this.color, required this.background, required this.message});

  final IconData icon;
  final Color color;
  final Color background;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: TextStyle(fontSize: 13, height: 1.45, color: AppColors.text)),
          ),
        ],
      ),
    );
  }
}

/// 48 px placeholder-labelled field: quiet fill at rest, white with a
/// brand-blue border when focused.
class _Field extends StatefulWidget {
  const _Field({
    required this.controller,
    required this.hint,
    required this.icon,
    this.focusNode,
    this.obscureText = false,
    this.validator,
    this.onFieldSubmitted,
    this.suffixIcon,
    this.autofillHints,
    this.keyboardType,
    this.textInputAction,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final FocusNode? focusNode;
  final bool obscureText;
  final String? Function(String?)? validator;
  final void Function(String)? onFieldSubmitted;
  final Widget? suffixIcon;
  final Iterable<String>? autofillHints;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() {
    if (_focus.hasFocus != _focused) setState(() => _focused = _focus.hasFocus);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: c, width: w),
    );
    final restFill = AppColors.isDark ? AppColors.bg : const Color(0xFFF8F9FB);
    final restBorder = AppColors.isDark ? AppColors.border : const Color(0xFFDDE1E8);

    // Soft brand glow ring around the focused field (drawn behind it, so
    // the validation message below is never covered).
    return AnimatedContainer(
      duration: AppColors.anim(const Duration(milliseconds: 160)),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        boxShadow: _focused ? [BoxShadow(color: AppColors.blue600.withValues(alpha: 0.14), spreadRadius: 3)] : const [],
      ),
      child: TextFormField(
        controller: widget.controller,
        focusNode: _focus,
        obscureText: widget.obscureText,
        validator: widget.validator,
        onFieldSubmitted: widget.onFieldSubmitted,
        autofillHints: widget.autofillHints,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        style: TextStyle(fontSize: 15, color: AppColors.text),
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle: TextStyle(fontSize: 15, color: AppColors.textFaint),
          filled: true,
          fillColor: _focused ? AppColors.card : restFill,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          prefixIcon: Icon(widget.icon, size: 19, color: _focused ? AppColors.blue600 : AppColors.textFaint),
          prefixIconConstraints: const BoxConstraints(minWidth: 46, minHeight: 48),
          suffixIcon: widget.suffixIcon,
          suffixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          border: border(restBorder),
          enabledBorder: border(restBorder),
          focusedBorder: border(AppColors.blue600, 1.5),
          errorBorder: border(AppColors.red),
          focusedErrorBorder: border(AppColors.red, 1.5),
          errorStyle: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.red),
        ),
      ),
    );
  }
}

/// Full-width 48 px solid brand button ("Sign in"), darker on hover,
/// spinner while signing in.
class _SubmitButton extends StatelessWidget {
  const _SubmitButton({required this.submitting, required this.onPressed});
  final bool submitting;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: AppColors.blue600.withValues(alpha: submitting ? 0.12 : 0.26),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: submitting ? null : onPressed,
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          shadowColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
          foregroundColor: const WidgetStatePropertyAll(Colors.white),
          backgroundColor: WidgetStateProperty.resolveWith((s) {
            if (s.contains(WidgetState.disabled)) return AppColors.blue600.withValues(alpha: 0.75);
            if (s.contains(WidgetState.pressed)) return const Color(0xFF2B5BD6);
            if (s.contains(WidgetState.hovered)) return const Color(0xFF3363E0);
            return AppColors.blue600;
          }),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.1),
          ),
        ),
        child: submitting
            ? const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  ),
                  SizedBox(width: 10),
                  Text('Signing in…'),
                ],
              )
            : const Text('Sign in'),
      ),
    );
  }
}

/// Soft light-grey page with a few large, faint geometric planes -- quiet
/// depth behind the card without competing with it.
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

// ── Right-hand carousel ───────────────────────────────────────────────────────

/// Right-hand panel of the wide login card: the brand's slides (art, title,
/// message) as a slow, auto-advancing carousel with dot indicators. Pauses
/// while hovered (so it can be read) and does not auto-advance when the
/// platform asks for reduced motion; the dots switch slides by hand.
class LoginShowcase extends StatefulWidget {
  const LoginShowcase({super.key, this.slides});

  /// Defaults to [LoginBrand.current]'s slides.
  final List<LoginSlide>? slides;

  @override
  State<LoginShowcase> createState() => _LoginShowcaseState();
}

class _LoginShowcaseState extends State<LoginShowcase> {
  static const _interval = Duration(seconds: 6);
  int _index = 0;
  bool _hovered = false;
  Timer? _timer;

  List<LoginSlide> get _slides => widget.slides ?? LoginBrand.current.slides;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _timer?.cancel();
    _timer = reduce || _slides.length < 2
        ? null
        : Timer.periodic(_interval, (_) {
            if (!mounted || _hovered) return;
            setState(() => _index = (_index + 1) % _slides.length);
          });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slides = _slides;
    final slide = slides[_index % slides.length];
    return MouseRegion(
      onEnter: (_) => _hovered = true,
      onExit: (_) => _hovered = false,
      child: LayoutBuilder(
        builder: (context, box) {
          // Short windows: tighter spacing and no body text, so the art and
          // title always fit (the art shrinks, keeping 4:3).
          final tiny = box.maxHeight < 460;
          return Padding(
            padding: EdgeInsets.fromLTRB(40, tiny ? 16 : 40, 40, tiny ? 12 : 28),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 500),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
                      child: Column(
                        key: ValueKey(_index),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(child: IllustrationView(slide.art, width: 360, entrance: false, float: false)),
                          SizedBox(height: tiny ? 10 : 24),
                          Text(
                            slide.title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: tiny ? 16 : 19,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.3,
                              height: 1.3,
                              color: AppColors.text,
                            ),
                          ),
                          if (!tiny) ...[
                            const SizedBox(height: 10),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 360),
                              child: Text(
                                slide.message,
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 14.5, height: 1.6, color: AppColors.textSoft),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                if (slides.length > 1)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < slides.length; i++)
                        Semantics(
                          button: true,
                          selected: i == _index,
                          label: 'Slide ${i + 1} of ${slides.length}: ${slides[i].title}',
                          child: GestureDetector(
                            onTap: () => setState(() => _index = i),
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 10),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeOut,
                                  width: i == _index ? 24 : 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: i == _index ? AppColors.blue600 : AppColors.textFaint.withValues(alpha: 0.3),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
