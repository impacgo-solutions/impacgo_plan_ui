import 'package:flutter/material.dart';

/// A reusable labeled date-picker input. Tapping opens Flutter's built-in
/// calendar picker and writes the chosen date as `yyyy-MM-dd` into [controller].
class DatePickerField extends StatefulWidget {
  final String? label;
  final TextEditingController controller;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final bool optional;
  final bool isDense;
  final SelectableDayPredicate? selectableDayPredicate;

  const DatePickerField({
    super.key,
    this.label,
    required this.controller,
    this.firstDate,
    this.lastDate,
    this.optional = false,
    this.isDense = false,
    this.selectableDayPredicate,
  });

  @override
  State<DatePickerField> createState() => _DatePickerFieldState();
}

class _DatePickerFieldState extends State<DatePickerField> {
  Future<void> _pick() async {
    final parsed = DateTime.tryParse(widget.controller.text.trim());
    final firstDate = widget.firstDate ?? DateTime(1900);
    final lastDate = widget.lastDate ?? DateTime(2100);
    var initialDate = parsed ?? DateTime.now();
    // showDatePicker asserts firstDate <= initialDate <= lastDate -- a
    // prefilled value (or "now", time of day included) outside the allowed
    // range must not crash the picker.
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;
    final predicate = widget.selectableDayPredicate;
    if (predicate != null && !predicate(initialDate)) {
      // showDatePicker asserts initialDate satisfies the predicate --
      // nudge forward to the nearest selectable day rather than crash.
      for (var i = 1; i <= 7 && !predicate(initialDate); i++) {
        initialDate = initialDate.add(const Duration(days: 1));
      }
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      selectableDayPredicate: predicate,
    );
    if (picked != null && mounted) {
      widget.controller.text =
          '${picked.year.toString().padLeft(4, '0')}-'
          '${picked.month.toString().padLeft(2, '0')}-'
          '${picked.day.toString().padLeft(2, '0')}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: widget.controller,
      readOnly: true,
      onTap: _pick,
      decoration: InputDecoration(
        hintText: widget.optional ? 'optional' : 'Select date',
        isDense: widget.isDense,
        suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
      ),
    );

    if (widget.label == null) return field;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.label!,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        field,
      ],
    );
  }
}
