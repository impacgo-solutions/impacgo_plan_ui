import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../data/plan_access.dart';
import '../data/plan_store.dart';
import '../providers/plan_providers.dart';
import '../widgets/screen_loader.dart';
import '../widgets/accordion/wms_accordion.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/toast/toast_service.dart';

enum _K { number, select, toggle }

class _S {
  final String key;
  final String label;
  final _K kind;
  final List<String> options;
  final String? help;
  final String? unit;
  const _S(this.key, this.label, this.kind, {this.options = const [], this.help, this.unit});
}

class _Group {
  final String title;
  final bool open;
  final List<_S> fields;
  const _Group(this.title, this.fields, {this.open = false});
}

const _groups = <_Group>[
  _Group('Planning parameters', open: true, [
    _S('planningHorizonDays', 'Planning horizon', _K.number, unit: 'days', help: 'How far ahead MRP and the MPS look.'),
    _S('frozenFenceDays', 'Frozen fence', _K.number, unit: 'days', help: 'Inside this window the plan is locked; changes need an exception.'),
    _S('slushyFenceDays', 'Slushy fence', _K.number, unit: 'days', help: 'Changes inside this window need approval.'),
    _S('defaultForecastModel', 'Default forecast model', _K.select,
        options: ['Moving Average', 'Exponential Smoothing', 'Holt-Winters', 'Manual']),
    _S('forecastBucket', 'Forecast time bucket', _K.select, options: ['Weekly', 'Monthly', 'Quarterly']),
    _S('lotSizing', 'Lot-sizing rule', _K.select, options: ['Lot-for-Lot', 'Fixed Order Quantity', 'Period Order Quantity', 'Min-Max']),
    _S('safetyStockMethod', 'Safety stock method', _K.select, options: ['Fixed quantity', 'Days of cover', 'Service-level based']),
  ]),
  _Group('Calendar, fences & numbering', [
    _S('planningBucket', 'Planning time bucket', _K.select, options: ['Day', 'Week', 'Month']),
    _S('demandFenceDays', 'Demand time fence', _K.number, unit: 'days', help: 'Inside this window only confirmed orders drive the plan; the forecast is ignored.'),
    _S('planningFenceDays', 'Planning time fence', _K.number, unit: 'days', help: 'Inside this window MRP does not create new planned orders automatically.'),
    _S('serviceLevelTarget', 'Service-level target', _K.number, unit: '%', help: 'Default for items with no target of their own.'),
    _S('workingDays', 'Working calendar', _K.select, options: ['Mon–Sat', 'Mon–Fri', 'Mon–Sun'], help: 'Holidays come from HRMS.'),
    _S('currency', 'Plan currency', _K.select, options: ['INR', 'USD', 'AED']),
    _S('numberingStyle', 'Document numbering', _K.select, options: ['Prefix + 3 digits (DS-001)', 'Prefix + 4 digits (DS-0001)', 'Prefix + year + 4 digits (DS-26-0001)']),
  ]),
  _Group('Capacity & accuracy thresholds', [
    _S('nearCapacityPct', 'Near-capacity warning', _K.number, unit: '%', help: 'Work centres at or above this load show "Near Capacity".'),
    _S('overloadPct', 'Overload threshold', _K.number, unit: '%', help: 'At or above this load a work centre is "Overloaded".'),
    _S('lowAccuracyPct', 'Low forecast accuracy', _K.number, unit: '%', help: 'Accuracy below this is flagged for review.'),
  ]),
  _Group('MRP & approvals', [
    _S('autoMrp', 'Automatic MRP run', _K.select,
        options: ['Off', 'Daily — 06:00', 'Weekly — Monday 06:00', 'Monthly — 1st 06:00']),
    _S('netChange', 'Net-change runs', _K.toggle, help: 'Re-plan only items that changed since the last run.'),
    _S('includeForecastInMrp', 'Include approved forecasts in MRP', _K.toggle),
    _S('consumeForecast', 'Consume forecast against sales orders', _K.toggle),
    _S('autoPublishApproved', 'Publish approved plans automatically', _K.toggle, help: 'Approved orders are sent to Make and Chain without a second click.'),
    _S('purchaseApprovalThreshold', 'Purchase approval threshold', _K.number, unit: '₹', help: 'Suggestions above this value need manager approval.'),
    _S('exceptionLateDays', 'Late-delivery exception after', _K.number, unit: 'days'),
  ]),
  _Group('Integration', [
    _S('syncSales', 'Receive demand from Sales / CRM', _K.toggle),
    _S('syncRetail', 'Receive store demand from Retail', _K.toggle),
    _S('syncChain', 'Exchange stock and PO data with Chain', _K.toggle),
    _S('syncMake', 'Exchange orders and progress with Make', _K.toggle),
    _S('syncHrms', 'Read shifts and leave from HRMS', _K.toggle),
    _S('publishFinance', 'Share plan cost summary with Finance (read-only)', _K.toggle,
        help: 'Plan never posts journals; Finance reads the summary.'),
    _S('retryAttempts', 'Retry attempts before dead letter', _K.number),
    _S('backoff', 'Retry back-off', _K.select, options: ['Fixed', 'Linear', 'Exponential']),
  ]),
];

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final Map<String, TextEditingController> _num = {};
  final Map<String, dynamic> _draft = {};
  bool _loaded = false;

  void _load(PlanStore s) {
    for (final c in _num.values) {
      c.dispose();
    }
    _num.clear();
    _draft
      ..clear()
      ..addAll(s.settings);
    for (final g in _groups) {
      for (final f in g.fields) {
        if (f.kind == _K.number) _num[f.key] = TextEditingController(text: '${s.settings[f.key] ?? ''}');
      }
    }
    _loaded = true;
  }

  @override
  void dispose() {
    for (final c in _num.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _save(PlanStore s) {
    final patch = <String, dynamic>{..._draft};
    for (final e in _num.entries) {
      final n = num.tryParse(e.value.text.trim().replaceAll(',', ''));
      if (n == null || n < 0) {
        ToastService.error(context, 'Enter a valid number for ${_label(e.key)}.');
        return;
      }
      patch[e.key] = n == n.roundToDouble() ? n.round() : n;
    }
    final near = patch['nearCapacityPct'] as num;
    final over = patch['overloadPct'] as num;
    if (near >= over || over > 150) {
      ToastService.error(context, 'Near-capacity must be lower than the overload threshold (and overload at most 150%).');
      return;
    }
    s.saveSettings(patch);
    ToastService.success(context, 'Planning settings saved.');
  }

  String _label(String key) {
    for (final g in _groups) {
      for (final f in g.fields) {
        if (f.key == key) return f.label;
      }
    }
    return key;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(planStoreProvider);
    if (!_loaded) _load(s);
    return PlanPage(
      title: 'Planning Settings',
      subtitle: 'Parameters that drive forecasting, MRP, capacity checks, approvals and integration.',
      actions: [
        OutlinedButton.icon(
          onPressed: () => setState(() => _load(s)),
          icon: const Icon(Icons.restart_alt_rounded, size: 16),
          label: const Text('Discard changes'),
        ),
        ElevatedButton.icon(
          onPressed: s.canEdit('settings') ? () => _save(s) : null,
          icon: const Icon(Icons.save_outlined, size: 16),
          label: const Text('Save Settings'),
        ),
      ],
      children: [
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final g in _groups)
            WmsAccordion(
              title: g.title,
              initiallyExpanded: g.open,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: LayoutBuilder(builder: (c, box) {
                  final two = box.maxWidth >= 640;
                  final w = two ? (box.maxWidth - 24) / 2 : box.maxWidth;
                  return Wrap(spacing: 24, runSpacing: 18, children: [
                    for (final f in g.fields) SizedBox(width: w, child: _field(f)),
                  ]);
                }),
              ),
            ),
        ]),
        SwitchListTile(
          title: const Text('Demo: fail the next screen load'),
          subtitle: const Text('Shows the error state with Retry on the next screen you open.'),
          value: ref.watch(simulateLoadErrorProvider),
          onChanged: (v) => ref.read(simulateLoadErrorProvider.notifier).state = v,
        ),
      ],
    );
  }

  Widget _field(_S f) {
    final help = f.help == null ? null : Padding(padding: const EdgeInsets.only(top: 4), child: Text(f.help!, style: TextStyle(fontSize: 11.5, color: AppColors.textSoft, height: 1.35)));
    switch (f.kind) {
      case _K.toggle:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(f.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
            Switch(value: _draft[f.key] == true, onChanged: (v) => setState(() => _draft[f.key] = v)),
          ]),
          ?help,
        ]);
      case _K.select:
        final cur = '${_draft[f.key]}';
        final opts = [...f.options];
        if (!opts.contains(cur)) opts.add(cur);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(f.label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: cur,
            isExpanded: true,
            items: [for (final o in opts) DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis))],
            onChanged: (v) => setState(() => _draft[f.key] = v),
          ),
          ?help,
        ]);
      case _K.number:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(f.label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: _num[f.key],
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
            decoration: InputDecoration(suffixText: f.unit == '₹' ? null : f.unit, prefixText: f.unit == '₹' ? '₹ ' : null),
          ),
          ?help,
        ]);
    }
  }
}
