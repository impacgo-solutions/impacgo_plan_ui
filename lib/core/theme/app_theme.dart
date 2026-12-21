import 'package:flutter/material.dart';
import 'app_colors.dart';

/// App-wide design tokens + Material theme.
///
/// Design system (applies to every screen through the Material theme and
/// the shared widgets in lib/widgets):
/// - Corner radius: [radiusSm] 8 (badges, checkboxes, chips), [radiusMd] 10
///   (buttons, fields, dropdowns, menus), [radius] 14 (cards, dialogs).
/// - Control height: [controlHeight] 40 (every button, field, dropdown and
///   search box), [controlHeightSm] 32 for small variants.
/// - Spacing: 8 px grid ([space1]..[space4] = 8/16/24/32); 24 between page
///   sections.
/// - Type scale: page title 24 semibold, section title 16 semibold, body 14,
///   secondary 13, labels 12 medium.
/// - Depth: page background -> card (hairline border + soft shadow,
///   [cardShadow]) -> nested boxes (border only, no shadow).
/// - Motion: 150 ms hover / press transitions ([hoverDuration]).
class AppTheme {
  AppTheme._();

  static const double radiusSm = 8;
  static const double radiusMd = 10;
  static const double radius = 14;

  static const double controlHeight = 40;
  static const double controlHeightSm = 32;

  static const double space1 = 8;
  static const double space2 = 16;
  static const double space3 = 24;
  static const double space4 = 32;

  /// Max width of page content on very wide monitors.
  static const double maxContentWidth = 1440;

  static const Duration hoverDuration = Duration(milliseconds: 150);

  /// Soft resting shadow for top-level cards (none in dark mode, where the
  /// border carries the edge).
  static List<BoxShadow> get cardShadow => AppColors.isDark
      ? const []
      : const [
          BoxShadow(color: Color(0x0A101828), blurRadius: 2, offset: Offset(0, 1)),
          BoxShadow(color: Color(0x0D101828), blurRadius: 12, offset: Offset(0, 4)),
        ];

  /// Raised shadow for a hovered, clickable card.
  static List<BoxShadow> get cardShadowHover => AppColors.isDark
      ? const [BoxShadow(color: Color(0x40000000), blurRadius: 16, offset: Offset(0, 6))]
      : const [
          BoxShadow(color: Color(0x0F101828), blurRadius: 4, offset: Offset(0, 2)),
          BoxShadow(color: Color(0x1A101828), blurRadius: 24, offset: Offset(0, 10)),
        ];

  /// Floating surfaces (menus, popovers).
  static List<BoxShadow> get popoverShadow => AppColors.isDark
      ? const [BoxShadow(color: Color(0x73000000), blurRadius: 24, offset: Offset(0, 10))]
      : const [
          BoxShadow(color: Color(0x14101828), blurRadius: 6, offset: Offset(0, 2)),
          BoxShadow(color: Color(0x1F101828), blurRadius: 28, offset: Offset(0, 12)),
        ];

  /// Light grey fill for the table header row.
  static Color get tableHeaderColor => AppColors.isDark ? const Color(0xFF1B2335) : const Color(0xFFF6F7FA);

  /// Hover tint for rows / list items.
  static Color get hoverTint => AppColors.isDark ? const Color(0x0DFFFFFF) : const Color(0xFFF5F8FF);

  /// Rebuilt fresh on every call so it always reflects the active
  /// [AppColors.isDark] mode — call this from a widget that rebuilds when
  /// [ThemeController] toggles, not from a `const` context.
  static ThemeData get current {
    // Base on a genuinely dark ThemeData in dark mode, not a light one with
    // `brightness` flipped afterward — Material3's own default component
    // colors (default ExpansionTile/IconButton/DropdownButton popup colors,
    // for anything that doesn't explicitly reference AppColors) derive from
    // the FULL ColorScheme the base was built with, not just the brightness
    // flag, so starting from the wrong base leaves those defaults stuck
    // looking light regardless of the toggle.
    // fontFamily here (not only on textTheme) so every Material default
    // style -- button labels, chips, tooltips, snackbars -- is Inter too,
    // instead of silently falling back to the browser's Roboto.
    final base = ThemeData(
      useMaterial3: true,
      brightness: AppColors.isDark ? Brightness.dark : Brightness.light,
      fontFamily: 'Inter',
    );
    // 'Inter' is bundled locally (pubspec.yaml `fonts:`), not fetched via
    // google_fonts — see the pubspec comment for why.
    final textTheme = base.textTheme
        .apply(fontFamily: 'Inter')
        .apply(bodyColor: AppColors.text, displayColor: AppColors.text)
        .copyWith(
          headlineSmall: const TextStyle(fontFamily: 'Inter', fontSize: 24, fontWeight: FontWeight.w600, height: 1.25),
          titleMedium: const TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, height: 1.35),
          bodyMedium: const TextStyle(fontFamily: 'Inter', fontSize: 14, height: 1.45),
          bodySmall: const TextStyle(fontFamily: 'Inter', fontSize: 13, height: 1.45),
          labelMedium: const TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w500),
          labelLarge: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600),
        )
        .apply(bodyColor: AppColors.text, displayColor: AppColors.text);

    final focusRing = BorderSide(color: AppColors.blue600.withValues(alpha: 0.55), width: 2);
    final controlShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMd));
    const buttonText = TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600);
    const buttonPadding = EdgeInsets.symmetric(horizontal: 16);
    const minSize = Size(64, controlHeight);

    OutlineInputBorder inputBorder(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: c, width: w),
        );

    return base.copyWith(
      brightness: AppColors.isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: AppColors.bg,
      // Popups (DropdownButton menus, PopupMenuButton) paint their Material
      // surface with canvasColor by default — without this it stays white
      // regardless of dark mode.
      canvasColor: AppColors.card,
      dividerColor: AppColors.border,
      // The web default; pinned so every platform (and flutter_test, whose
      // Android default InkSparkle shader can't load) gets the same splash.
      splashFactory: InkRipple.splashFactory,
      hintColor: AppColors.textFaint,
      hoverColor: hoverTint,
      focusColor: AppColors.blue600.withValues(alpha: 0.12),
      iconTheme: IconThemeData(color: AppColors.textSoft),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: const Color(0x33101828),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: BorderSide(color: AppColors.border),
        ),
        textStyle: TextStyle(fontFamily: 'Inter', color: AppColors.text, fontSize: 14),
        labelTextStyle: WidgetStatePropertyAll(TextStyle(fontFamily: 'Inter', color: AppColors.text, fontSize: 14)),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(AppColors.card),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(8),
          shadowColor: const WidgetStatePropertyAll(Color(0x33101828)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusMd),
              side: BorderSide(color: AppColors.border),
            ),
          ),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(AppColors.card),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(8),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusMd),
              side: BorderSide(color: AppColors.border),
            ),
          ),
        ),
      ),
      colorScheme: base.colorScheme.copyWith(
        brightness: AppColors.isDark ? Brightness.dark : Brightness.light,
        primary: AppColors.blue600,
        secondary: AppColors.indigo,
        tertiary: AppColors.amber,
        surface: AppColors.card,
        error: AppColors.red,
        onSurface: AppColors.text,
        onSurfaceVariant: AppColors.textSoft,
        onPrimary: Colors.white,
      ),
      textTheme: textTheme,
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: AppColors.border),
        ),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: DividerThemeData(color: AppColors.border, thickness: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        isDense: true,
        // 40 px tall with the 14 px body text.
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        hintStyle: TextStyle(fontFamily: 'Inter', fontSize: 14, color: AppColors.textFaint),
        labelStyle: TextStyle(fontFamily: 'Inter', fontSize: 14, color: AppColors.textSoft),
        floatingLabelStyle: TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.blue600),
        border: inputBorder(AppColors.border),
        enabledBorder: inputBorder(AppColors.border),
        disabledBorder: inputBorder(AppColors.border.withValues(alpha: 0.6)),
        focusedBorder: inputBorder(AppColors.blue600, 1.5),
        errorBorder: inputBorder(AppColors.red),
        focusedErrorBorder: inputBorder(AppColors.red, 1.5),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.blue600,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: minSize,
          padding: buttonPadding,
          iconSize: 18,
          shape: controlShape,
          textStyle: buttonText,
        ).copyWith(
          // Main action: slightly deeper blue on hover / press, focus ring
          // for keyboard users.
          backgroundColor: WidgetStateProperty.resolveWith((s) {
            if (s.contains(WidgetState.disabled)) return AppColors.blue600.withValues(alpha: 0.45);
            if (s.contains(WidgetState.pressed)) return const Color(0xFF2B5BD6);
            if (s.contains(WidgetState.hovered)) return const Color(0xFF3363E0);
            return AppColors.blue600;
          }),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? Colors.white.withValues(alpha: 0.85) : Colors.white,
          ),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          side: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.focused) ? focusRing : null),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.text,
          minimumSize: minSize,
          padding: buttonPadding,
          iconSize: 18,
          shape: controlShape,
          textStyle: buttonText,
        ).copyWith(
          side: WidgetStateProperty.resolveWith((s) {
            if (s.contains(WidgetState.focused)) return focusRing;
            if (s.contains(WidgetState.hovered)) return BorderSide(color: AppColors.textFaint.withValues(alpha: 0.6));
            return BorderSide(color: AppColors.border);
          }),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.hovered) ? hoverTint : AppColors.card,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.blue600,
          minimumSize: const Size(48, controlHeight),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          iconSize: 18,
          shape: controlShape,
          textStyle: buttonText,
        ).copyWith(
          side: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.focused) ? focusRing : null),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColors.textSoft,
          shape: controlShape,
          iconSize: 20,
        ).copyWith(
          side: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.focused) ? focusRing : null),
        ),
      ),
      // Filter / choice chips: pill shape, no check mark; selected = soft
      // brand tint with brand text.
      chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(),
        showCheckmark: false,
        backgroundColor: AppColors.card,
        selectedColor: AppColors.blue50,
        labelStyle: TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textSoft),
        secondaryLabelStyle: const TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.blue600),
        side: BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      // Material segmented buttons get the same look as AppSegmented.
      segmentedButtonTheme: SegmentedButtonThemeData(
        selectedIcon: const SizedBox.shrink(),
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, 36)),
          visualDensity: VisualDensity.compact,
          textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w600)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.blue50 : AppColors.card,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.blue600 : AppColors.textSoft,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: AppColors.border)),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMd))),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: AppColors.navy900, borderRadius: BorderRadius.circular(radiusSm)),
        textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: Colors.white),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        waitDuration: const Duration(milliseconds: 400),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        // Dialogs cap their own width (DialogSize); a small inset lets them
        // use a phone's full width instead of losing 80px to margins.
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
        titleTextStyle: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.text),
        // Same rhythm as the shared dialog shell: 24 px sides, buttons
        // right-aligned with an 8 px gap.
        actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
        contentTextStyle: TextStyle(fontFamily: 'Inter', fontSize: 14, height: 1.5, color: AppColors.textSoft),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.navy900,
        contentTextStyle: const TextStyle(fontFamily: 'Inter', color: Colors.white, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMd)),
      ),
      dataTableTheme: DataTableThemeData(
        // Light grey header row, semibold 12 px labels with a little
        // tracking; 48 px rows with a hover tint.
        headingRowColor: WidgetStateProperty.all(tableHeaderColor),
        headingRowHeight: 44,
        headingTextStyle: TextStyle(
          fontFamily: 'Inter',
          color: AppColors.textSoft,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
        dataRowColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.hovered) ? hoverTint : null,
        ),
        dataTextStyle: TextStyle(fontFamily: 'Inter', color: AppColors.text, fontSize: 13.5),
        dividerThickness: 1,
      ),
    );
  }
}
