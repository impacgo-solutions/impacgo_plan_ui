import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';

/// Marks "inside a card" for the widgets below it, so a card nested in
/// another card (or a table inside a card) drops its shadow and keeps only
/// a hairline border -- two levels of depth, never a stack of shadows.
class CardDepth extends InheritedWidget {
  const CardDepth({super.key, required super.child});

  static bool isNested(BuildContext context) => context.dependOnInheritedWidgetOfExactType<CardDepth>() != null;

  @override
  bool updateShouldNotify(CardDepth oldWidget) => false;
}

/// The one card surface used across the app: white (dark: card colour),
/// hairline border, 14 px corners, a soft shadow at the top level only.
/// When [onTap] is set it lifts slightly on hover (150 ms) and shows a
/// click cursor.
class AppCard extends StatefulWidget {
  const AppCard({super.key, required this.child, this.onTap, this.padding, this.semanticLabel, this.gradient});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final String? semanticLabel;

  /// Optional tinted background (e.g. the page's focal card).
  final Gradient? gradient;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final nested = CardDepth.isNested(context);
    final clickable = widget.onTap != null;
    final lifted = clickable && _hover;
    final radius = BorderRadius.circular(nested ? AppTheme.radiusMd : AppTheme.radius);

    Widget box = AnimatedContainer(
      duration: AppColors.anim(AppTheme.hoverDuration),
      curve: Curves.easeOut,
      transform: Matrix4.translationValues(0, lifted && !nested ? -2 : 0, 0),
      padding: widget.padding,
      decoration: BoxDecoration(
        color: widget.gradient == null ? AppColors.card : null,
        gradient: widget.gradient,
        borderRadius: radius,
        border: Border.all(
          color: lifted ? AppColors.blue600.withValues(alpha: 0.35) : AppColors.border,
        ),
        boxShadow: nested ? null : (lifted ? AppTheme.cardShadowHover : AppTheme.cardShadow),
      ),
      child: CardDepth(
        child: Material(
          // Container above only paints a background -- without a Material
          // ancestor here, any ListTile-based child (SwitchListTile,
          // CheckboxListTile, ...) can't paint ink splashes and Flutter
          // asserts "ListTile background color or ink splashes may be
          // invisible" on every build.
          type: MaterialType.transparency,
          child: widget.child,
        ),
      ),
    );

    // Own paint layer: the blurred shadow and the hover lift repaint this card only, not the whole page.
    box = RepaintBoundary(child: box);
    if (!clickable) return box;
    box = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: widget.onTap, child: box),
    );
    return Semantics(button: true, label: widget.semanticLabel, child: box);
  }
}

/// Card header: 52 px tall, 16 px semibold title, optional hint / trailing
/// widget, hairline divider underneath.
class CardHeader extends StatelessWidget {
  const CardHeader({super.key, required this.title, this.hint, this.trailing, this.onTap});

  final String title;
  final String? hint;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final header = Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.1,
                color: AppColors.text,
              ),
            ),
          ),
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width >= 700 ? 380 : 220),
                child: Text(
                  hint!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 13, color: AppColors.textFaint),
                ),
              ),
            ),
          ?trailing,
          if (onTap != null)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textFaint),
            ),
        ],
      ),
    );
    if (onTap == null) return header;
    return InkWell(
      onTap: onTap,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(AppTheme.radius)),
      child: header,
    );
  }
}

/// Ported from app.js `.card` / `.card-head` / `.card-pad` — the generic bordered
/// card-with-header used across nearly every module screen.
class SectionCard extends StatelessWidget {
  final String? title;
  final String? hint;
  final Widget child;
  final EdgeInsets padding;

  const SectionCard({
    super.key,
    this.title,
    this.hint,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) CardHeader(title: title!, hint: hint),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Puts [child] (an empty / error state) in an [AppCard] when it would
/// otherwise float on the page background -- so every empty tab looks the
/// same. Left as-is when already inside a card or table, inside a dialog /
/// popup, or when [compact] (side panels, pickers).
Widget frameIfLoose(BuildContext context, Widget child, {bool compact = false}) {
  if (compact || CardDepth.isNested(context)) return child;
  if (ModalRoute.of(context) is PopupRoute) return child;
  return AppCard(child: child);
}
