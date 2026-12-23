import 'package:flutter/material.dart';

/// Lets the tab on show put its buttons (Export, Add) in the page header, at
/// the top right, where HRMS keeps them.
class HeaderSlot extends ValueNotifier<List<Widget>> {
  HeaderSlot() : super(const []);
  Object? _owner;
  bool _disposed = false;

  void publish(Object owner, List<Widget> actions) {
    _owner = owner;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed && _owner == owner) value = actions;
    });
  }

  void clear(Object owner) {
    if (_owner != owner) return;
    _owner = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed && _owner == null) value = const [];
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class HeaderSlotScope extends InheritedWidget {
  final HeaderSlot slot;
  const HeaderSlotScope({super.key, required this.slot, required super.child});

  static HeaderSlot? of(BuildContext context) => context.getInheritedWidgetOfExactType<HeaderSlotScope>()?.slot;

  @override
  bool updateShouldNotify(HeaderSlotScope old) => old.slot != slot;
}
