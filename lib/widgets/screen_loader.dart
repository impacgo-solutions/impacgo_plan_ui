import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'load_error_state.dart';
import 'loading_state.dart';

/// Demo switch (Planning Settings): the next screen opened fails to load, so
/// the error state and its Retry can be seen. There is no backend, so nothing
/// fails on its own.
final simulateLoadErrorProvider = StateProvider<bool>((ref) => false);

/// Bumped by a page's refresh button to read the screen's data again.
final reloadProvider = StateProvider<int>((ref) => 0);

/// Shows a skeleton while a screen "loads", then the screen, or an error state
/// with Retry. The short delay stands in for the ERP read.
class ScreenLoader extends ConsumerStatefulWidget {
  final String viewId;
  final Widget child;
  const ScreenLoader({super.key, required this.viewId, required this.child});

  static const delay = Duration(milliseconds: 300);

  @override
  ConsumerState<ScreenLoader> createState() => _ScreenLoaderState();
}

class _ScreenLoaderState extends ConsumerState<ScreenLoader> {
  Timer? _timer;
  bool _loading = true;
  bool _failed = false;
  // Once shown, the screen stays mounted so a refresh keeps its tab and filters.
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _timer?.cancel();
    _timer = Timer(ScreenLoader.delay, () {
      setState(() {
        _loading = false;
        // Settings holds the switch, so it never fails itself.
        _failed = widget.viewId != 'settings' && ref.read(simulateLoadErrorProvider);
        if (!_failed) _shown = true;
      });
    });
  }

  void _retry() {
    ref.read(simulateLoadErrorProvider.notifier).state = false;
    setState(() {
      _loading = true;
      _failed = false;
    });
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(reloadProvider, (_, _) {
      setState(() {
        _loading = true;
        _failed = false;
      });
      _load();
    });
    final busy = _loading || _failed;
    final state = SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: _loading
          ? const LoadingState()
          : LoadErrorState(message: 'The planning data did not arrive. Check the connection and try again.', onRetry: _retry),
    );
    if (!_shown) return busy ? state : widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(offstage: busy, child: widget.child),
        if (busy) state,
      ],
    );
  }
}
