import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

enum ToastKind { success, error, warning, info }

/// One message in the toast stack.
class ToastData {
  ToastData(this.message, this.kind) : id = _nextId++;
  static int _nextId = 0;

  final int id;
  final String message;
  final ToastKind kind;
}

/// The app-wide toast layer. [ToastHost] sits ABOVE the root Navigator (it
/// wraps MaterialApp's `builder` child), so every toast paints over dialogs
/// and their barriers, dropdown menus, drawers and the sidebar -- all of
/// which are Navigator routes or live inside one. [ToastService] is the
/// only thing that talks to it.
class ToastController {
  ToastController._();
  static final instance = ToastController._();

  static const _maxVisible = 3;

  final toasts = ValueNotifier<List<ToastData>>(const []);
  final Map<int, Timer> _timers = {};
  final Map<int, DateTime> _deadline = {};
  final Map<int, Duration> _left = {};

  /// True while a [ToastHost] is mounted (false in bare widget tests).
  bool attached = false;

  /// How long a toast stays: errors and warnings longer than confirmations,
  /// and long messages longer still (about one extra second per 60 chars).
  static Duration durationFor(ToastKind kind, String message) {
    final base = switch (kind) {
      ToastKind.success => 3500,
      ToastKind.info => 4000,
      ToastKind.warning => 5000,
      ToastKind.error => 6000,
    };
    final extra = (message.length ~/ 60).clamp(0, 6) * 1000;
    return Duration(milliseconds: base + extra);
  }

  void show(String message, ToastKind kind) {
    final text = message.trim();
    if (text.isEmpty) return;
    // The same message already on screen: restart its timer instead of
    // stacking a duplicate (e.g. a button tapped twice).
    for (final t in toasts.value) {
      if (t.message == text && t.kind == kind) {
        _schedule(t.id, durationFor(kind, text));
        return;
      }
    }
    final toast = ToastData(text, kind);
    final next = [...toasts.value, toast];
    while (next.length > _maxVisible) {
      _cancel(next.removeAt(0).id);
    }
    toasts.value = next;
    _schedule(toast.id, durationFor(kind, text));
  }

  /// Drops every toast and its timer -- when the host goes away (app
  /// teardown, or the end of a widget test, which fails on pending timers).
  void clear() {
    for (final t in _timers.values) {
      t.cancel();
    }
    _timers.clear();
    _deadline.clear();
    _left.clear();
    toasts.value = const [];
  }

  void dismiss(int id) {
    _cancel(id);
    toasts.value = [for (final t in toasts.value) if (t.id != id) t];
  }

  /// Hovering a toast holds it on screen; leaving resumes the countdown.
  void pause(int id) {
    final deadline = _deadline[id];
    if (deadline == null) return;
    _timers.remove(id)?.cancel();
    final left = deadline.difference(DateTime.now());
    _left[id] = left.isNegative ? const Duration(milliseconds: 800) : left;
  }

  void resume(int id) {
    final left = _left.remove(id);
    if (left != null) _schedule(id, left < const Duration(milliseconds: 800) ? const Duration(milliseconds: 800) : left);
  }

  void _schedule(int id, Duration after) {
    _timers.remove(id)?.cancel();
    _left.remove(id);
    _deadline[id] = DateTime.now().add(after);
    _timers[id] = Timer(after, () => dismiss(id));
  }

  void _cancel(int id) {
    _timers.remove(id)?.cancel();
    _deadline.remove(id);
    _left.remove(id);
  }
}

/// Wrap MaterialApp's navigator with this (`builder: (c, child) =>
/// ToastHost(child: child!)`): the child, then the toast layer on top.
class ToastHost extends StatefulWidget {
  const ToastHost({super.key, required this.child});
  final Widget child;

  @override
  State<ToastHost> createState() => _ToastHostState();
}

class _ToastHostState extends State<ToastHost> {
  final _controller = ToastController.instance;

  @override
  void initState() {
    super.initState();
    _controller.attached = true;
  }

  @override
  void dispose() {
    _controller.attached = false;
    _controller.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final phone = width < 640;
    // Clamp: a transiently tiny viewport (window being resized, docked
    // devtools) must never produce a negative width constraint.
    final toastWidth = phone ? (width - 24).clamp(0.0, double.infinity) : 440.0;
    final padding = MediaQuery.paddingOf(context);
    return Stack(
      children: [
        widget.child,
        // Larger screens: top-centre, just below the 64 px top bar -- clear
        // of the top bar's buttons, every page header's action buttons
        // (right), the sidebar (left) and dialog Save / Cancel (bottom).
        // Phones: along the bottom, so the compact top bar stays reachable.
        Positioned(
          top: phone ? null : padding.top + 64 + 12,
          bottom: phone ? padding.bottom + 16 : null,
          left: phone ? 12 : (width - toastWidth) / 2,
          child: ValueListenableBuilder<List<ToastData>>(
            valueListenable: _controller.toasts,
            builder: (context, toasts, _) => SizedBox(
              width: toastWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final t in toasts)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ToastCard(key: ValueKey(t.id), toast: t, controller: _controller),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ToastCard extends StatefulWidget {
  const _ToastCard({super.key, required this.toast, required this.controller});
  final ToastData toast;
  final ToastController controller;

  @override
  State<_ToastCard> createState() => _ToastCardState();
}

class _ToastCardState extends State<_ToastCard> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 240))..forward();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  static String _title(ToastKind kind) => switch (kind) {
        ToastKind.success => 'Success',
        ToastKind.error => 'Error',
        ToastKind.warning => 'Needs attention',
        ToastKind.info => 'Info',
      };

  /// "Headline — detail" messages show the headline in bold with the detail
  /// under it; any other message gets the kind's title as its headline.
  static (String, String?) _split(ToastKind kind, String message) {
    final i = message.indexOf(' — ');
    if (i > 0 && i < 140) {
      final rest = message.substring(i + 3).trim();
      if (rest.isNotEmpty) {
        return (message.substring(0, i).trim(), rest[0].toUpperCase() + rest.substring(1));
      }
    }
    return (_title(kind), message);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.toast;
    final (IconData icon, Color accent, Color tint) = switch (t.kind) {
      ToastKind.success => (Icons.check_circle_rounded, AppColors.green, AppColors.greenBg),
      ToastKind.error => (Icons.error_rounded, AppColors.red, AppColors.redBg),
      ToastKind.warning => (Icons.warning_amber_rounded, AppColors.amber, AppColors.amberBg),
      ToastKind.info => (Icons.info_rounded, AppColors.blue500, AppColors.blue50),
    };
    final (headline, detail) = _split(t.kind, t.message);
    final curve = CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic);
    const base = TextStyle(fontFamily: 'Inter', decoration: TextDecoration.none);
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, -0.3), end: Offset.zero).animate(curve),
        child: ScaleTransition(
          scale: Tween(begin: 0.97, end: 1.0).animate(curve),
          // Click-through: the toast never blocks what's under it -- only its
          // close button takes clicks. The translucent MouseRegion still sees
          // the pointer, so hovering holds the toast on screen.
          child: MouseRegion(
            hitTestBehavior: HitTestBehavior.translucent,
            onEnter: (_) => widget.controller.pause(t.id),
            onExit: (_) => widget.controller.resume(t.id),
            // liveRegion: screen readers announce the message as it appears.
            child: Semantics(
              liveRegion: true,
              container: true,
              label: '${_title(t.kind)}: ${t.message}',
              child: Stack(
                children: [
                  IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 24, offset: const Offset(0, 8)),
                          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 1)),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(width: 4, color: accent),
                                Expanded(
                                  child: Padding(
                                    // Right padding leaves room for the close button.
                                    padding: const EdgeInsets.fromLTRB(14, 13, 42, 12),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
                                          alignment: Alignment.center,
                                          child: Icon(icon, color: accent, size: 19),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: ExcludeSemantics(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Padding(
                                                  padding: const EdgeInsets.only(top: 1),
                                                  child: Text(
                                                    headline,
                                                    style: base.copyWith(
                                                      color: AppColors.text,
                                                      fontSize: 13.5,
                                                      fontWeight: FontWeight.w700,
                                                      height: 1.35,
                                                    ),
                                                  ),
                                                ),
                                                if (detail != null) ...[
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    detail,
                                                    style: base.copyWith(
                                                      color: AppColors.textSoft,
                                                      fontSize: 12.5,
                                                      height: 1.45,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // No Tooltip here: this layer sits above the Navigator's
                  // Overlay, which Tooltip needs -- a semantics label instead.
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Semantics(
                      button: true,
                      label: 'Dismiss notification',
                      child: Material(
                        type: MaterialType.transparency,
                        child: IconButton(
                          onPressed: () => widget.controller.dismiss(t.id),
                          icon: Icon(Icons.close_rounded, size: 17, color: AppColors.textSoft),
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.all(8),
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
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
    );
  }
}
