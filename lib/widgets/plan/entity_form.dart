import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/plan_access.dart';
import '../../data/plan_core.dart';
import '../../data/plan_store.dart';
import '../date_picker_field.dart';
import '../form/required_field.dart';
import '../modal/form_dialog_shell.dart';
import '../searchable_dropdown.dart';
import '../toast/toast_service.dart';

const _labelStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w600);

/// Text fields that name another record are picked from a list, as HRMS
/// picks an employee or a branch: (form, field) -> (list, field to show).
const _references = {
  'resources.workCenter': ('workCenters', 'workCenter'),
  'maintWindows.machine': ('machines', 'machine'),
  'demandNet.period': ('mps', 'period'),
  'roughCut.period': ('mps', 'period'),
};

/// Clock fields ('09:00'), picked rather than typed.
const _timeKeys = {'startTime', 'endTime'};

List<String>? _referenceOptions(PlanStore store, EntityDef def, FieldDef f) {
  final ref = _references['${def.id}.${f.key}'];
  if (ref == null) return null;
  return {for (final r in store.list(ref.$1)) '${r[ref.$2] ?? ''}'}.where((v) => v.isNotEmpty).toList();
}

/// An example from the existing records, for an empty box.
String? _example(PlanStore store, EntityDef def, FieldDef f) {
  if (f.hint != null) return f.hint;
  if (f.secret || f.type == FT.longText) return null;
  for (final r in store.list(def.id)) {
    final v = '${r[f.key] ?? ''}'.trim();
    if (v.isNotEmpty && v.length <= 40) return 'e.g. $v';
  }
  return null;
}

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

  /// Only these fields (one section of a record); null shows every field.
  Set<String>? only,
}) async {
  final editing = existing != null;
  if (!store.canEditEntity(def.id)) {
    ToastService.error(context, store.deniedMessage(def.id));
    return null;
  }
  final base = <String, dynamic>{
    if (!editing && def.defaults != null) ...def.defaults!(),
    if (!editing && preset != null) ...preset,
    if (editing) ...existing,
  };
  final fields = def.fields.where((f) => f.inForm && f.compute == null && !(editing && f.secret) && (only == null || only.contains(f.key))).toList();
  final controllers = <String, TextEditingController>{};
  final values = <String, String?>{};
  for (final f in fields) {
    final v = base[f.key];
    if (_isPick(store, def, f)) {
      values[f.key] = (v == null || '$v'.isEmpty) ? null : '$v';
    } else {
      controllers[f.key] = TextEditingController(text: v == null ? '' : '$v');
    }
  }
  String? savedCode;
  final refs = {for (final f in fields) f.key: _referenceOptions(store, def, f)};
  final examples = {for (final f in fields) if (!editing) f.key: _example(store, def, f)};
  // The record's own number is shown, never typed (HRMS "Asset Tag").
  final showCode = only == null && !fields.any((f) => f.key == def.codeKey);
  final codeLabel = def.field(def.codeKey)?.label ?? '${def.singular} ID';
  final wide = fields.length > 6 || fields.any((f) => f.type == FT.longText);

  await showDialog<bool>(
    context: context,
    builder: (dctx) => _DisposeWith(
      controllers: controllers.values,
      child: StatefulBuilder(
      builder: (dctx, setState) => FormDialogShell(
        title: editing ? 'Edit ${def.singular}' : 'Add ${def.singular}',
        saveLabel: editing ? 'Save Changes' : 'Create ${def.singular}',
        maxWidth: wide ? DialogSize.lg : DialogSize.md,
        maxHeight: 640,
        onSave: () {
          final rec = <String, dynamic>{};
          for (final f in fields) {
            if (_isPick(store, def, f)) {
              rec[f.key] = values[f.key] ?? '';
            } else {
              final t = controllers[f.key]!.text.trim();
              if (_isNumeric(f.type)) {
                final n = num.tryParse(t.replaceAll(',', ''));
                rec[f.key] = n == null ? (t.isEmpty ? null : t) : (n == n.roundToDouble() && f.type != FT.decimal ? n.round() : n);
              } else {
                rec[f.key] = f.secret ? '' : t;
              }
            }
          }
          final merged = {...base, ...rec}..removeWhere((k, _) => fields.any((f) => f.secret && f.key == k));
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
              if (showCode)
                SizedBox(
                  width: colW,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(codeLabel, style: _labelStyle),
                    const SizedBox(height: 6),
                    InputDecorator(
                      decoration: const InputDecoration(enabled: false),
                      child: Text(editing ? '${existing[def.codeKey]}' : 'Generated automatically',
                          overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ]),
                ),
              for (final f in fields)
                SizedBox(
                  width: (f.full || f.type == FT.longText) ? box.maxWidth : colW,
                  child: _fieldWidget(dctx, f, controllers, values, setState, editing && f.key == def.codeKey,
                      options: refs[f.key], hint: examples[f.key] ?? f.hint),
                ),
            ],
          );
        }),
      ),
      ),
    ),
  );
  return savedCode;
}

/// Disposes the form's controllers when the dialog is really gone: showDialog
/// returns while the closing animation can still rebuild the fields.
class _DisposeWith extends StatefulWidget {
  final Iterable<TextEditingController> controllers;
  final Widget child;
  const _DisposeWith({required this.controllers, required this.child});

  @override
  State<_DisposeWith> createState() => _DisposeWithState();
}

class _DisposeWithState extends State<_DisposeWith> {
  @override
  void dispose() {
    for (final c in widget.controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

bool _isPick(PlanStore store, EntityDef def, FieldDef f) =>
    f.type == FT.select || f.type == FT.badge || _references.containsKey('${def.id}.${f.key}');

Future<void> _pickTime(BuildContext context, TextEditingController c) async {
  final parts = c.text.split(':');
  final initial = parts.length == 2
      ? TimeOfDay(hour: int.tryParse(parts[0]) ?? 9, minute: int.tryParse(parts[1]) ?? 0)
      : const TimeOfDay(hour: 9, minute: 0);
  final picked = await showTimePicker(context: context, initialTime: initial);
  if (picked == null) return;
  c.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
}

Widget _fieldWidget(
  BuildContext ctx,
  FieldDef f,
  Map<String, TextEditingController> controllers,
  Map<String, String?> values,
  StateSetter setState,
  bool readOnly, {
  List<String>? options,
  String? hint,
}) {
  final label = f.required ? '${f.label} *' : f.label;
  Widget input;
  switch (options != null ? FT.select : f.type) {
    case FT.select:
    case FT.badge:
      final opts = [...options ?? f.options];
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
            // An optional choice can be cleared again, as in HRMS.
            if (!f.required && f.type != FT.badge) const DropdownMenuItem<String>(value: '', child: Text('Not set')),
            for (final o in opts)
              DropdownMenuItem<String>(
                value: o,
                child: Text(f.optionLabel?.call(o) ?? o, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: readOnly ? null : (v) => setState(() => values[f.key] = (v == null || v.isEmpty) ? null : v),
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
    case FT.text when _timeKeys.contains(f.key):
      final c = controllers[f.key]!;
      input = RequiredField.text(
        label: f.label,
        controller: c,
        essential: f.required,
        child: TextField(
          controller: c,
          readOnly: true,
          onTap: () => _pickTime(ctx, c),
          decoration: InputDecoration(
            hintText: '--:--',
            suffixIcon: IconButton(
              tooltip: 'Pick time',
              icon: const Icon(Icons.access_time, size: 18),
              onPressed: () => _pickTime(ctx, c),
            ),
          ),
        ),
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
          if (f.secret) {
            if (f.matches != null) return c.text == controllers[f.matches]!.text ? null : 'Passwords do not match.';
            return c.text.length < 8 ? 'Use at least 8 characters.' : null;
          }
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
          obscureText: f.secret,
          minLines: f.type == FT.longText ? 3 : 1,
          maxLines: f.type == FT.longText ? 5 : 1,
          keyboardType: numeric
              ? const TextInputType.numberWithOptions(decimal: true, signed: true)
              : (f.type == FT.longText ? TextInputType.multiline : TextInputType.text),
          inputFormatters: numeric ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\-]'))] : null,
          decoration: InputDecoration(
            hintText: hint,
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
