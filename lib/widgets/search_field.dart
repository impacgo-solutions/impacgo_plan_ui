import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_colors.dart';

/// A search box with real interactive feedback: the border/icon highlight
/// blue on focus (with a soft glow), and a clear ("×") button appears once
/// there's text to clear — replacing the plain, always-the-same-grey-border
/// search boxes that made every list screen's toolbar look inert even
/// though the search itself worked.
class AppSearchField extends StatefulWidget {
  final String hintText;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;
  final double? width;

  /// Text shown when the field first appears (e.g. a search restored after
  /// a refresh); ignored when [controller] is given.
  final String? initialValue;

  /// Puts the cursor in the box as soon as it appears.
  final bool autofocus;

  /// Ctrl+K / Cmd+K jumps to this box, and it shows that hint while idle.
  final bool shortcut;

  const AppSearchField({
    super.key,
    required this.hintText,
    this.onChanged,
    this.controller,
    this.width,
    this.initialValue,
    this.autofocus = false,
    this.shortcut = false,
  });

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController(text: widget.initialValue);
  final _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() => setState(() => _focused = _focusNode.hasFocus));
    _controller.addListener(_onTextChanged);
    if (widget.shortcut) HardwareKeyboard.instance.addHandler(_onKey);
  }

  bool _onKey(KeyEvent e) {
    if (e is! KeyDownEvent || e.logicalKey != LogicalKeyboardKey.keyK) return false;
    final keys = HardwareKeyboard.instance;
    if (!(keys.isControlPressed || keys.isMetaPressed) || !mounted) return false;
    _focusNode.requestFocus();
    return true;
  }

  void _onTextChanged() => setState(() {});

  @override
  void dispose() {
    if (widget.shortcut) HardwareKeyboard.instance.removeHandler(_onKey);
    _focusNode.dispose();
    _controller.removeListener(_onTextChanged);
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      child: AnimatedContainer(
        duration: AppColors.anim(const Duration(milliseconds: 130)),
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: _focused ? AppColors.card : AppColors.bg,
          border: Border.all(
            color: _focused ? AppColors.blue500 : AppColors.border,
            width: _focused ? 1.4 : 1,
          ),
          borderRadius: BorderRadius.circular(10),
          boxShadow: _focused
              ? [
                  BoxShadow(
                    color: AppColors.blue500.withValues(alpha: 0.14),
                    spreadRadius: 3,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Icon(
              Icons.search_rounded,
              size: 18,
              color: _focused ? AppColors.blue600 : AppColors.textFaint,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                autofocus: widget.autofocus,
                onChanged: widget.onChanged,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, disabledBorder: InputBorder.none,
                  hintText: widget.hintText,
                  contentPadding: EdgeInsets.zero,
                  hintStyle: TextStyle(fontSize: 14, color: AppColors.textFaint),
                ),
                style: TextStyle(fontSize: 14, color: AppColors.text),
              ),
            ),
            if (_controller.text.isNotEmpty)
              InkWell(
                onTap: _clear,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(Icons.close_rounded, size: 16, color: AppColors.textFaint),
                ),
              )
            else if (widget.shortcut && !_focused)
              ExcludeSemantics(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text('Ctrl K',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textFaint)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
