import 'package:flutter/material.dart';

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

  const AppSearchField({
    super.key,
    required this.hintText,
    this.onChanged,
    this.controller,
    this.width,
    this.initialValue,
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
  }

  void _onTextChanged() => setState(() {});

  @override
  void dispose() {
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
              ),
          ],
        ),
      ),
    );
  }
}
