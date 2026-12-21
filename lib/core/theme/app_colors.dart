import 'package:flutter/material.dart';

/// Color tokens ported 1:1 from wms_ui_prototype/styles.css `:root` (light)
/// and `:root[data-theme="dark"]` (dark — dead CSS in the source prototype,
/// never toggled by app.js; wired up for real via the topbar toggle here).
///
/// Tokens that switch between modes are exposed as getters driven by
/// [isDark], so every existing `AppColors.x` call site keeps working
/// unchanged while still picking up the active mode on every rebuild.
/// Accent tones (navy/blue/green/amber/red/purple/teal/pink/cyan) are not
/// overridden by the source's dark block, so they stay `const` and identical
/// in both modes.
class AppColors {
  AppColors._();

  static bool isDark = false;

  /// True only during the single frame in which the theme flips (see
  /// ThemeNotifier.toggle). Implicit animations (AnimatedContainer focus /
  /// hover glows) pass their duration through [anim] so their colours jump
  /// with the rest of the app instead of tweening behind it.
  static bool themeSwitching = false;

  static Duration anim(Duration d) => themeSwitching ? Duration.zero : d;

  static const navy950 = Color(0xFF141B2D);
  static const navy900 = Color(0xFF182234);
  static const navy800 = Color(0xFF1F2B42);

  static const blue600 = Color(0xFF3B6FEF);
  static const blue500 = Color(0xFF4F7BF5);

  static const green = Color(0xFF17A673);
  static const amber = Color(0xFFE8A325);
  static const red = Color(0xFFE6493F);
  static const purple = Color(0xFF7C5CFC);

  /// Brand secondary: indigo, matched to the logo's blue -> indigo
  /// gradient (#7495F3 -> #655FF6). Used sparingly -- the brand gradient on
  /// focal surfaces (active nav item, hero card, avatars) -- never for
  /// status, which keeps green / amber / red.
  static const indigo = Color(0xFF6366F1);

  /// Primary -> secondary, the logo's own direction.
  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [blue600, indigo],
  );
  static const teal = Color(0xFF14B8A6);
  static const pink = Color(0xFFEC5A9D);
  static const cyan = Color(0xFF0EA5C4);

  static Color get blue100 =>
      isDark ? const Color(0xFF213259) : const Color(0xFFE4ECFF);
  static Color get blue50 =>
      isDark ? const Color(0xFF1A2740) : const Color(0xFFEEF3FF);

  static Color get bg =>
      isDark ? const Color(0xFF0F1420) : const Color(0xFFF3F5FA);
  static Color get card =>
      isDark ? const Color(0xFF161D2E) : const Color(0xFFFFFFFF);
  static Color get border =>
      isDark ? const Color(0xFF26304A) : const Color(0xFFE6E9F2);
  static Color get text =>
      isDark ? const Color(0xFFE7EAF3) : const Color(0xFF1C2434);
  static Color get textSoft =>
      isDark ? const Color(0xFFA3AABF) : const Color(0xFF5B6478);
  static Color get textFaint =>
      isDark ? const Color(0xFF717A92) : const Color(0xFF8A91A3);

  static Color get greenBg =>
      isDark ? const Color(0xFF12302A) : const Color(0xFFE3F8EF);
  static Color get amberBg =>
      isDark ? const Color(0xFF332B16) : const Color(0xFFFDF1DC);
  static Color get redBg =>
      isDark ? const Color(0xFF3A1F22) : const Color(0xFFFBE6E4);
  static Color get indigoBg =>
      isDark ? const Color(0xFF22224A) : const Color(0xFFEEF0FF);
  static Color get purpleBg =>
      isDark ? const Color(0xFF251F42) : const Color(0xFFEDE9FF);
  static Color get tealBg =>
      isDark ? const Color(0xFF123832) : const Color(0xFFDCFAF5);
  static Color get pinkBg =>
      isDark ? const Color(0xFF3A1F30) : const Color(0xFFFCE6F1);
  static Color get cyanBg =>
      isDark ? const Color(0xFF102F3A) : const Color(0xFFDFF4F9);

  /// Named palette lookup used wherever the source passes a CSS var name as a string
  /// (e.g. stat card bg/fg pairs like `'var(--blue-50)'`/`'var(--blue-600)'`).
  static Map<String, Color> get byToken => {
    'blue-50': blue50,
    'blue-100': blue100,
    'blue-600': blue600,
    'green': green,
    'green-bg': greenBg,
    'amber': amber,
    'amber-bg': amberBg,
    'red': red,
    'red-bg': redBg,
    'purple': purple,
    'purple-bg': purpleBg,
    'teal': teal,
    'teal-bg': tealBg,
    'pink': pink,
    'pink-bg': pinkBg,
    'cyan': cyan,
    'cyan-bg': cyanBg,
  };
}
