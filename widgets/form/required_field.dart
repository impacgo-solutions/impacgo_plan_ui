import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Field validation shared by every create / edit form.
///
/// Fields are OPTIONAL by default: an empty [RequiredField] never blocks a
/// save. Only one marked `essential: true` -- kept for data integrity or
/// security (login email / password / role, the name or date that defines a
/// record, a value the database can't store without) -- is mandatory. A
/// [RequiredField.validator] (e.g. a valid email) still runs whenever the
/// field holds a value, essential or not.
///
/// Wrap each input in a [RequiredField]; the enclosing
/// [FormValidationScope] (every [FormDialogShell] provides one) checks them
/// all when the form is submitted:
///
/// * an empty field gets a red border and "<Label> is required." under it,
///   the form scrolls to the first one, and submission is blocked;
/// * the red state clears by itself as soon as the field holds valid data
///   (it listens to the field's controller / [RequiredField.listenable]).
///
/// The red border comes from an InputDecorationTheme override, so it works
/// for TextField, TextFormField, the searchable dropdowns and the date / time
/// pickers alike -- anything drawn with an InputDecorator.
class FormValidationController {
  final List<_RequiredFieldState> _fields = [];
  bool _submitted = false;

  /// True once the user has tried to submit: from then on every field shows
  /// its own state live.
  bool get submitted => _submitted;

  void _register(_RequiredFieldState field) {
    if (!_fields.contains(field)) _fields.add(field);
  }

  void _unregister(_RequiredFieldState field) => _fields.remove(field);

  /// Marks every missing field red and returns the number missing (0 = ok).
  /// Scrolls the first missing field into view.
  int validate() {
    _submitted = true;
    final missing = <_RequiredFieldState>[];
    for (final f in List.of(_fields)) {
      if (!f.mounted) continue;
      f._refresh();
      if (f._error != null) missing.add(f);
    }
    if (missing.isNotEmpty) {
      final ctx = missing.first.context;
      Scrollable.maybeOf(ctx) != null
          ? Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 250), alignment: 0.2)
          : null;
    }
    return missing.length;
  }

  /// The message each field currently shows (after [validate]) -- "<Label>
  /// is required." for an empty essential field, else its validator's text.
  List<String> get errorMessages => [
        for (final f in _fields)
          if (f.mounted && f._error != null) f._error!,
      ];

  /// Labels of the fields currently missing (after [validate]).
  List<String> get missingLabels => [
        for (final f in _fields)
          if (f.mounted && f._error != null) f.widget.label,
      ];

  /// Forget the "submitted" state (e.g. a form that resets after saving).
  void reset() {
    _submitted = false;
    for (final f in List.of(_fields)) {
      if (f.mounted) f._refresh();
    }
  }
}

/// Provides a [FormValidationController] to the [RequiredField]s below it.
class FormValidationScope extends StatefulWidget {
  const FormValidationScope({super.key, required this.child, this.controller});

  final Widget child;

  /// Pass one to call [FormValidationController.validate] from your own
  /// submit handler; otherwise the scope makes its own (reach it with
  /// [FormValidationScope.of]).
  final FormValidationController? controller;

  static FormValidationController? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ValidationInherited>()?.controller;

  /// Convenience for a submit handler: validates the nearest scope and
  /// returns true when every required field is filled.
  static bool validate(BuildContext context) => (of(context)?.validate() ?? 0) == 0;

  @override
  State<FormValidationScope> createState() => _FormValidationScopeState();
}

class _FormValidationScopeState extends State<FormValidationScope> {
  late FormValidationController _own = FormValidationController();

  FormValidationController get _controller => widget.controller ?? _own;

  @override
  void didUpdateWidget(FormValidationScope old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller && widget.controller == null) {
      _own = FormValidationController();
    }
  }

  @override
  Widget build(BuildContext context) => _ValidationInherited(controller: _controller, child: widget.child);
}

class _ValidationInherited extends InheritedWidget {
  const _ValidationInherited({required this.controller, required super.child});
  final FormValidationController controller;

  @override
  bool updateShouldNotify(_ValidationInherited old) => old.controller != controller;
}

/// One validated input. [label] names it in the message ("<label> is
/// required."), with any trailing " *" dropped. Empty is only an error when
/// [essential] is true; [validator] applies to any filled value.
class RequiredField extends StatefulWidget {
  /// General form: [isFilled] says whether the field has a value;
  /// [listenable] (a controller / ValueNotifier) triggers the live
  /// re-check. For values kept in a StatefulBuilder's local variable, the
  /// rebuild after setState re-checks too.
  const RequiredField({
    super.key,
    required this.label,
    required this.isFilled,
    required this.child,
    this.listenable,
    this.validator,
    this.message,
    this.essential = false,
  });

  /// A text input: filled when [controller] holds non-blank text.
  RequiredField.text({
    super.key,
    required this.label,
    required TextEditingController controller,
    required this.child,
    this.validator,
    this.message,
    this.essential = false,
  })  : isFilled = (() => controller.text.trim().isNotEmpty),
        listenable = controller;

  /// A selection (dropdown, date, chip set...): filled when [value] is
  /// non-null and, for strings / collections, not empty.
  RequiredField.value({
    super.key,
    required this.label,
    required Object? Function() value,
    required this.child,
    this.listenable,
    this.validator,
    this.message,
    this.essential = false,
  }) : isFilled = (() => _hasValue(value()));

  final String label;
  final bool Function() isFilled;
  final Widget child;
  final Listenable? listenable;

  /// Optional extra check once filled: return a message for invalid data
  /// (e.g. "Enter a valid email address."), null when fine.
  final String? Function()? validator;

  /// Overrides the default "<label> is required." text.
  final String? message;

  /// True only for a field the record genuinely can't be saved without
  /// (data integrity / security). Otherwise an empty value is accepted.
  final bool essential;

  static bool _hasValue(Object? v) {
    if (v == null) return false;
    if (v is String) return v.trim().isNotEmpty;
    if (v is Iterable) return v.isNotEmpty;
    if (v is Map) return v.isNotEmpty;
    return true;
  }

  @override
  State<RequiredField> createState() => _RequiredFieldState();
}

class _RequiredFieldState extends State<RequiredField> {
  FormValidationController? _scope;
  String? _error;

  String get _name {
    final l = widget.label.trim();
    return l.endsWith('*') ? l.substring(0, l.length - 1).trim() : l;
  }

  String? _compute() {
    if (!widget.isFilled()) {
      return widget.essential ? (widget.message ?? '$_name is required.') : null;
    }
    return widget.validator?.call();
  }

  /// Re-evaluate; only shows an error once the form has been submitted.
  void _refresh() {
    final next = (_scope?.submitted ?? false) ? _compute() : null;
    if (next != _error) setState(() => _error = next);
  }

  void _onChanged() {
    if (mounted) _refresh();
  }

  @override
  void initState() {
    super.initState();
    widget.listenable?.addListener(_onChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = FormValidationScope.of(context);
    if (scope != _scope) {
      _scope?._unregister(this);
      _scope = scope;
      _scope?._register(this);
      // Appearing after a failed submit (e.g. on the tab a form switched to
      // to show the problem): show its state straight away.
      if (_scope?.submitted ?? false) _error = _compute();
    }
  }

  @override
  void didUpdateWidget(RequiredField old) {
    super.didUpdateWidget(old);
    if (old.listenable != widget.listenable) {
      old.listenable?.removeListener(_onChanged);
      widget.listenable?.addListener(_onChanged);
    }
    // A parent rebuild (e.g. a dropdown's setState) may have filled it.
    if (_error != null || (_scope?.submitted ?? false)) {
      final next = (_scope?.submitted ?? false) ? _compute() : null;
      _error = next;
    }
  }

  @override
  void dispose() {
    widget.listenable?.removeListener(_onChanged);
    _scope?._unregister(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    if (error == null) return widget.child;
    final theme = Theme.of(context);
    final base = theme.inputDecorationTheme;
    final red = AppColors.red;
    OutlineInputBorder outline(double w) => OutlineInputBorder(
          borderRadius: (base.enabledBorder is OutlineInputBorder)
              ? (base.enabledBorder! as OutlineInputBorder).borderRadius
              : BorderRadius.circular(8),
          borderSide: BorderSide(color: red, width: w),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Theme(
          data: theme.copyWith(
            inputDecorationTheme: base.copyWith(
              enabledBorder: outline(1.4),
              focusedBorder: outline(1.8),
              border: outline(1.4),
            ),
          ),
          child: widget.child,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 5, left: 2),
          child: Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(Icons.error_outline_rounded, size: 13, color: red),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(error, style: TextStyle(fontSize: 11.5, color: red, height: 1.3)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
