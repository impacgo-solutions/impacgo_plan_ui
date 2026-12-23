import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/breakpoints.dart';
import '../../core/utils/formatters.dart';
import '../../data/plan_access.dart';
import '../../data/plan_core.dart';
import '../../data/plan_store.dart';
import '../modal/form_dialog_shell.dart';
import '../tabs/wms_tab_scaffold.dart';
import '../toast/toast_service.dart';
import 'entity_actions.dart';
import 'entity_form.dart';
import 'plan_badge.dart';
import 'plan_cells.dart';

/// Detail view of one record: Overview / Timeline / Attachments / Comments /
/// Audit Log (the prototype's right drawer, as an HRMS-style dialog).
Future<void> showRecordDialog(BuildContext context, PlanStore store, EntityDef def, String code) {
  return showDialog<void>(
    context: context,
    builder: (_) => _RecordDialog(store: store, def: def, code: code),
  );
}

class _RecordDialog extends StatefulWidget {
  final PlanStore store;
  final EntityDef def;
  final String code;
  const _RecordDialog({required this.store, required this.def, required this.code});

  @override
  State<_RecordDialog> createState() => _RecordDialogState();
}

class _RecordDialogState extends State<_RecordDialog> {
  final _tabs = WmsTabController(0);
  final _comment = TextEditingController();

  @override
  void dispose() {
    _tabs.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _attach() async {
    final c = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dc) => AlertDialog(
        title: const Text('Attach file', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: TextField(
              controller: c,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'File name, e.g. supplier-quote.pdf')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dc).pop(), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.of(dc).pop(c.text.trim()), child: const Text('Attach')),
        ],
      ),
    );
    c.dispose();
    if (name == null || name.isEmpty) return;
    widget.store.addAttachment(widget.def.id, widget.code, name,
        'Uploaded ${fmtDate(DateTime.now())} · ${widget.store.userName}');
    if (mounted) ToastService.success(context, 'File attached.');
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final def = widget.def;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final rec = store.find(def.id, widget.code);
        if (rec == null) {
          return FormDialogShell(
            title: def.singular,
            saveLabel: 'Close',
            onSave: () => true,
            child: const Text('This record no longer exists.'),
          );
        }
        final phone = context.isPhone;
        final actions = [for (final a in def.actions) if (a.visible(rec)) a];
        final status = rec['status'];
        const tabLabels = ['Overview', 'Timeline', 'Attachments', 'Comments', 'Audit Log'];
        return Dialog(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: DialogSize.lg,
              maxHeight: MediaQuery.sizeOf(context).height - (phone ? 40 : 80),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(phone ? 16 : 22, 14, phone ? 8 : 14, 12),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(def.titleOf(rec),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 3),
                        Text(def.subtitleOf(rec),
                            style: TextStyle(fontSize: 12.5, color: AppColors.textSoft),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                        if (status is String && status.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Align(alignment: Alignment.centerLeft, child: PlanBadge(status)),
                        ],
                      ]),
                    ),
                    IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close)),
                  ]),
                ),
                if (actions.any((a) => store.canRun(def.id, a.approval)) ||
                    ((def.canEdit || def.canDelete) && store.canEditEntity(def.id)))
                  Padding(
                    padding: EdgeInsets.fromLTRB(phone ? 16 : 22, 0, phone ? 16 : 22, 12),
                    child: Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final a in actions.where((a) => store.canRun(def.id, a.approval)))
                        a.primary
                            ? ElevatedButton.icon(
                                onPressed: () => runPlanAction(context, store, def, a, rec),
                                icon: Icon(a.icon, size: 16),
                                label: Text(a.label),
                              )
                            : OutlinedButton.icon(
                                style: a.danger
                                    ? OutlinedButton.styleFrom(foregroundColor: AppColors.red)
                                    : null,
                                onPressed: () => runPlanAction(context, store, def, a, rec),
                                icon: Icon(a.icon, size: 16),
                                label: Text(a.label),
                              ),
                      if (def.canEdit && store.canEditEntity(def.id))
                        OutlinedButton.icon(
                          onPressed: () => showEntityForm(context, store, def, existing: rec),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Edit'),
                        ),
                      if (def.canDelete && store.canEditEntity(def.id))
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(foregroundColor: AppColors.red),
                          onPressed: () async {
                            final ok = await deletePlanRecord(context, store, def, rec);
                            if (ok && context.mounted) Navigator.of(context).pop();
                          },
                          icon: const Icon(Icons.delete_outline, size: 16),
                          label: const Text('Delete'),
                        ),
                    ]),
                  ),
                const Divider(height: 1),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(phone ? 16 : 22),
                    child: WmsTabScaffold(
                      tabLabels: tabLabels,
                      controller: _tabs,
                      tabViews: [
                        _overview(rec),
                        _timeline(rec),
                        _attachments(rec),
                        _comments(rec),
                        _auditLog(rec),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _overview(Rec rec) {
    // A name column with the code as its sub-line already shows that code.
    final subKeys = {for (final f in widget.def.fields) if (f.inDetail && f.subKey != null) f.subKey!};
    final title = widget.def.titleOf(rec);
    final headerHasStatus = rec['status'] is String && (rec['status'] as String).isNotEmpty;
    final fields = widget.def.fields.where((f) {
      if (!f.inDetail || subKeys.contains(f.key)) return false;
      if (f.key == 'status' && f.compute == null && headerHasStatus) return false; // badge in header
      if (f.key == widget.def.codeKey && title.contains('${rec[f.key]}')) return false; // id in title
      final txt = f.text(rec);
      final subtitle = widget.def.subtitleOf(rec);
      if (f.type != FT.badge && f.type != FT.longText && f.key != 'status') {
        if (txt == title || txt == subtitle || (f.strong && title.contains(txt))) return false; // already in the header
      }
      return true;
    }).toList();
    return LayoutBuilder(builder: (c, box) {
      final two = box.maxWidth >= 480;
      final w = two ? (box.maxWidth - 20) / 2 : box.maxWidth;
      return Wrap(spacing: 20, runSpacing: 16, children: [
        for (final f in fields)
          SizedBox(
            width: f.type == FT.longText ? box.maxWidth : w,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.label.toUpperCase(),
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: AppColors.textFaint)),
              const SizedBox(height: 4),
              fieldCell(f, rec, detail: true),
            ]),
          ),
      ]);
    });
  }

  Widget _timeline(Rec rec) {
    var items = widget.store.timelineOf(widget.def.id, widget.code);
    if (items.isEmpty) items = [{'title': 'Record created', 'when': 'Seed data'}];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < items.length; i++)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              width: 22,
              child: Column(children: [
                const SizedBox(height: 4),
                Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: AppColors.blue600, shape: BoxShape.circle)),
                if (i < items.length - 1) Expanded(child: Container(width: 2, color: AppColors.border)),
              ]),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${items[i]['title']}',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text('${items[i]['when']}', style: TextStyle(fontSize: 12, color: AppColors.textSoft)),
                ]),
              ),
            ),
          ]),
        ),
    ]);
  }

  Widget _attachments(Rec rec) {
    final items = widget.store.attachmentsOf(widget.def.id, widget.code);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
            onPressed: widget.store.canEditEntity(widget.def.id) ? _attach : null,
            icon: const Icon(Icons.attach_file, size: 16),
            label: const Text('Attach file')),
      ),
      const SizedBox(height: 12),
      if (items.isEmpty)
        Text('No attachments yet.', style: TextStyle(color: AppColors.textSoft))
      else
        for (final a in items)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              Icon(Icons.description_outlined, size: 20, color: AppColors.blue600),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${a['name']}',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      overflow: TextOverflow.ellipsis),
                  Text('${a['meta']}',
                      style: TextStyle(fontSize: 11.5, color: AppColors.textSoft),
                      overflow: TextOverflow.ellipsis),
                ]),
              ),
            ]),
          ),
    ]);
  }

  Widget _comments(Rec rec) {
    final items = widget.store.commentsOf(widget.def.id, widget.code);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (items.isEmpty) Text('No comments yet.', style: TextStyle(color: AppColors.textSoft)),
      for (final cm in items)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${cm['by']} · ${fmtDate(cm['when'])}',
                style: TextStyle(fontSize: 11.5, color: AppColors.textSoft, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('${cm['text']}', style: const TextStyle(fontSize: 13)),
          ]),
        ),
      const SizedBox(height: 4),
      TextField(
          controller: _comment,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(hintText: 'Add a comment…')),
      const SizedBox(height: 10),
      Align(
        alignment: Alignment.centerRight,
        child: ElevatedButton(
          onPressed: !widget.store.canEditEntity(widget.def.id) ? null : () {
            final t = _comment.text.trim();
            if (t.isEmpty) return;
            widget.store.addComment(widget.def.id, widget.code, t);
            _comment.clear();
          },
          child: const Text('Post Comment'),
        ),
      ),
    ]);
  }

  Widget _auditLog(Rec rec) {
    final title = widget.def.titleOf(rec);
    final rows = widget.store
        .list('audit')
        .where((a) => '${a['entity']}'.contains(title) || '${a['entity']}'.contains(widget.code))
        .take(30)
        .toList();
    if (rows.isEmpty) {
      return Text('No audit entries for this record yet.', style: TextStyle(color: AppColors.textSoft));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final a in rows)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${a['action']}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
            Text('${a['actor']} · ${a['ts']} · ${a['ip']}',
                style: TextStyle(fontSize: 12, color: AppColors.textSoft)),
          ]),
        ),
    ]);
  }
}
