import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Loading placeholder: a softly pulsing skeleton shaped like the content
/// that is coming (a row of stat tiles and table rows; a few lines when
/// [compact]) instead of a bare spinner. [message] is shown small underneath
/// and announced to screen readers. The pulse stops when the platform asks
/// for reduced motion.
class LoadingState extends StatefulWidget {
  final String? message;
  final bool compact;

  const LoadingState({super.key, this.message, this.compact = false});

  @override
  State<LoadingState> createState() => _LoadingStateState();
}

class _LoadingStateState extends State<LoadingState> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Widget _bar(double height, {double? width, double radius = 6}) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.isDark ? Colors.white.withValues(alpha: 0.07) : const Color(0xFFE9ECF2),
          borderRadius: BorderRadius.circular(radius),
        ),
      );

  Widget _compact() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _bar(12, width: 160),
          const SizedBox(height: 10),
          _bar(12),
          const SizedBox(height: 10),
          _bar(12, width: 220),
        ],
      );

  Widget _full(double width) {
    final tiles = width >= 900 ? 4 : (width >= 520 ? 3 : 2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (var i = 0; i < tiles; i++) ...[
              if (i > 0) const SizedBox(width: 16),
              Expanded(
                child: Container(
                  height: 84,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [_bar(24, width: 24, radius: 7), const SizedBox(width: 10), Expanded(child: _bar(10))]),
                      const Spacer(),
                      _bar(18, width: 70),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 24),
        Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              for (var r = 0; r < 5; r++)
                Container(
                  height: r == 0 ? 44 : 48,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    border: r == 4 ? null : Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(flex: 3, child: Align(alignment: Alignment.centerLeft, child: _bar(r == 0 ? 9 : 11, width: r == 0 ? 80 : 150))),
                      Expanded(flex: 2, child: Align(alignment: Alignment.centerLeft, child: _bar(r == 0 ? 9 : 11, width: r == 0 ? 60 : 100))),
                      if (width >= 520)
                        Expanded(flex: 2, child: Align(alignment: Alignment.centerLeft, child: _bar(r == 0 ? 9 : 18, width: r == 0 ? 50 : 64, radius: 9))),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.message ?? 'Loading',
      liveRegion: true,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: widget.compact ? 12 : 8, horizontal: widget.compact ? 4 : 0),
        child: LayoutBuilder(
          builder: (context, c) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              FadeTransition(
                opacity: Tween(begin: 0.55, end: 1.0).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
                child: ExcludeSemantics(
                  child: widget.compact ? _compact() : _full(c.maxWidth.isFinite ? c.maxWidth : 800),
                ),
              ),
              if (widget.message != null) ...[
                const SizedBox(height: 12),
                ExcludeSemantics(
                  child: Text(
                    widget.message!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textFaint, fontSize: 13),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
