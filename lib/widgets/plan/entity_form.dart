import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/plan_core.dart';
import '../../data/plan_store.dart';
import '../date_picker_field.dart';
import '../form/required_field.dart';
import '../modal/form_dialog_shell.dart';
import '../searchable_dropdown.dart';
import '../toast/toast_service.dart';

const _labelStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w600);

bool _isNumeric(FT t) =>
    t == FT.number || t == FT.money || t == FT.decimal || t == FT.percent || t == FT.progress;

/// Add / Edit dialog generated from an [EntityDef]'s fields. Returns the
/// saved record's code, or null when cancelled.
Future<String?> showEntityForm(
  BuildContext context,
  PlanStore store,
  EntityDef def, {
  Rec? existing,
  Rec? preset,
}) async {
  final editing = existing != null;
  final base = <String, dynamic>{
    if (!editing && def.defaults != null) ...def.defaults!(),
    if (!editing && preset != null) ...preset,
    if (editing) ...existing,
  };
  final fields = def.fields.where((f) => f.inForm && f.compute == null).toList();
  final controllers = <String, TextEditingController>{};
  final values = <String, String?>{};
  for (final f in fields) {
    final v = base[f.key];
    if (f.type == FT.select || f.type == FT.badge) {
      values[f.key] = (v == null || '$v'.isEmpty) ? null : '$v';
    } else {
      controllers[f.key] = TextEditingController(text: v == null ? '' : '$v');
    }
  }
  String? savedCode;
  final wide = fields.length > 6 || fields.any((f) => f.type == FT.longText);

  await showDialog<bool>(
    context: context,
    builder: (dctx) => StatefulBuilder(
      builder: (dctx, setState) => FormDialogShell(
        title: editing ? 'Edit ${def.singular}' : 'Add ${def.singular}',
        saveLabel: editing ? 'Save Changes' : 'Create ${def.singular}',
        maxWidth: wide ? DialogSize.lg : DialogSize.md,
        maxHeight: 640,
        onSave: () {
          final rec = <String, dynamic>{};
          for (final f in fields) {
            if (f.type == FT.select || f.type == FT.badge) {
              rec[f.key] = values[f.key] ?? '';
            } else {
              final t = controllers[f.key]!.text.trim();
              if (_isNumeric(f.type)) {
                final n = num.tryParse(t.replaceAll(',', ''));
                rec[f.key] = n == null ? (t.isEmpty ? null : t) : (n == n.roundToDouble() && f.type != FT.decimal ? n.round() : n);
              } else {
                rec[f.key] = t;
              }
            }
          }
          final merged = {...base, ...rec};
          def.beforeSave?.call(merged);
          if (editing) {
            store.update(def.id, '${existing[def.codeKey]}', merged);
            savedCode = '${existing[def.codeKey]}';
          } else {
            final r = store.add(def.id, merged);
            savedCode = '${r[def.codeKey]}';
          }
          ToastService.success(dctx, '${def.singular} ${editing ? 'updated' : 'created'}.');
          return true;
        },
        child: LayoutBuilder(builder: (c, box) {
          final twoCol = box.maxWidth >= 460;
          final colW = twoCol ? (box.maxWidth - 16) / 2 : box.maxWidth;
          return Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final f in fields)
                SizedBox(
                  width: (f.full || f.type == FT.longText) ? box.maxWidth : colW,
                  child: _fieldWidget(dctx, f, controllers, values, setState, editing && f.key == def.codeKey),
                ),
            ],
          );
        }),
      ),
    ),
  );
  for (final c in controllers.values) {
    c.dispose();
  }
  return savedCode;
}

Widget _fieldWidget(
  BuildContext ctx,
  FieldDef f,
  Map<String, TextEditingController> controllers,
  Map<String, String?> values,
  StateSetter setState,
  bool readOnly,
) {
  final label = f.required ? '${f.label} *' : f.label;
  Widget input;
  switch (f.type) {
    case FT.select:
    case FT.badge:
      final opts = [...f.options];
      final cur = values[f.key];
      if (cur != null && !opts.contains(cur)) opts.add(cur);
      input = RequiredField.value(
        label: f.label,
        value: () => values[f.key],
        essential: f.required,
        child: SearchableDropdownFormField<String>(
          value: cur,
          isExpanded: true,
          hint: Text(f.hint ?? 'Select ${f.label.toLowerCase()}', overflow: TextOverflow.ellipsis),
          items: [
            for (final o in opts)
              DropdownMenuItem<String>(
                value: o,
                child: Text(f.optionLabel?.call(o) ?? o, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: readOnly ? null : (v) => setState(() => values[f.key] = v),
        ),
      );
      break;
    case FT.date:
      final c = controllers[f.key]!;
      input = RequiredField.text(
        label: f.label,
        controller: c,
        essential: f.required,
        child: DatePickerField(controller: c),
      );
      break;
    default:
      final c = controllers[f.key]!;
      final numeric = _isNumeric(f.type);
      input = RequiredField.text(
        label: f.label,
        controller: c,
        essential: f.required,
        validator: () {
          if (!numeric) return null;
          final n = num.tryParse(c.text.trim().replaceAll(',', ''));
          if (n == null) return 'Enter a valid number.';
          if (f.min != null && n < f.min!) return '${f.label} must be at least ${f.min}.';
          final mx = f.max ?? (f.type == FT.percent || f.type == FT.progress ? 100 : null);
          if (mx != null && n > mx) return '${f.label} must be at most $mx.';
          return null;
        },
        child: TextField(
          controller: c,
          readOnly: readOnly,
          minLines: f.type == FT.longText ? 3 : 1,
          maxLines: f.type == FT.longText ? 5 : 1,
          keyboardType: numeric
              ? const TextInputType.numberWithOptions(decimal: true, signed: true)
              : (f.type == FT.longText ? TextInputType.multiline : TextInputType.text),
          inputFormatters: numeric ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\-]'))] : null,
          decoration: InputDecoration(
            hintText: f.hint,
            suffixText: f.type == FT.percent || f.type == FT.progress
                ? '%'
                : (f.type == FT.money ? null : f.unit),
            prefixText: f.type == FT.money ? '₹ ' : null,
          ),
        ),
      );
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: _labelStyle, maxLines: 2, overflow: TextOverflow.ellipsis),
      const SizedBox(height: 6),
      input,
    ],
  );
}
