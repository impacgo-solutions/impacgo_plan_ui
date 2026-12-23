import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/plan_access.dart';
import '../../data/plan_core.dart';
import '../../data/plan_store.dart';
import '../../providers/plan_providers.dart';
import '../accordion/wms_accordion.dart';
import '../back_nav_bar.dart';
import '../page_scaffold.dart';
import '../section_card.dart';
import '../tabs/wms_tab_scaffold.dart';
import '../toast/toast_service.dart';
import 'entity_actions.dart';
import 'entity_form.dart';
import 'plan_badge.dart';
import 'plan_cells.dart';

/// Opens the record as a nested screen: it takes over the page area (side menu
/// and top bar stay) and Back returns to where it was opened from.
void openRecordPage(BuildContext context, EntityDef def, String code) {
  final container = ProviderScope.containerOf(context, listen: false);
  // Opened from a pop-up (search, calendar): close it so the page is visible.
  Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
  container.read(recordPageProvider.notifier).state = RecordRef(def.id, code);
}

void closeRecordPage(BuildContext context) =>
    ProviderScope.containerOf(context, listen: false).read(recordPageProvider.notifier).state = null;

/// One record, laid out like an HRMS detail screen: back bar, title with Edit
/// at the top right, status, workflow actions, then stacked section cards.
class RecordPage extends StatefulWidget {
  final PlanStore store;
  final EntityDef def;
  final String code;

  /// Name of the screen underneath, for the path at the top.
  final String screen;
  const RecordPage({super.key, required this.store, required this.def, required this.code, required this.screen});

  @override
  State<RecordPage> createState() => _RecordPageState();
}

class _RecordPageState extends State<RecordPage> {
  final _comment = TextEditingController();

  @override
  void dispose() {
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
        final back = BackNavBar(
          breadcrumb: '${widget.screen} / ${widget.code}',
          onBack: () => closeRecordPage(context),
        );
        if (rec == null) {
          return PageScaffold(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              back,
              const SizedBox(height: 16),
              const Text('This record no longer exists.'),
            ]),
          );
        }
        final actions = [for (final a in def.actions) if (a.visible(rec) && store.canRun(def.id, a.approval)) a];
        final mayEdit = def.canEdit && store.canEditEntity(def.id);
        final mayDelete = def.canDelete && store.canEditEntity(def.id);
        return PageScaffold(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            back,
            const SizedBox(height: 14),
            _header(rec, actions, mayEdit: mayEdit, mayDelete: mayDelete),
            const SizedBox(height: 16),
            WmsTabScaffold(
              tabLabels: const ['Details', 'Timeline', 'Attachments', 'Comments', 'Audit Log'],
              tabViews: [
                _details(rec, mayEdit),
                _card(_timeline(rec)),
                _card(_attachments(rec)),
                _card(_comments(rec)),
                _card(_auditLog(rec)),
              ],
            ),
          ]),
        );
      },
    );
  }

  Widget _card(Widget child) => AppCard(child: child);

  /// HRMS profile header: initials for a person, the name with its status
  /// beside it, then the main actions, "More" and Edit at the top right.
  Widget _header(Rec rec, List<ActionDef> actions, {required bool mayEdit, required bool mayDelete}) {
    final store = widget.store;
    final def = widget.def;
    final title = def.titleOf(rec);
    final subtitle = def.subtitleOf(rec);
    final status = rec['status'];
    final badge = status is String && status.isNotEmpty ? PlanBadge(status) : null;
    void run(ActionDef a) => runPlanAction(context, store, def, a, rec);
    Future<void> delete() async {
      final ok = await deletePlanRecord(context, store, def, rec);
      if (ok && mounted) closeRecordPage(context);
    }

    final shown = [for (final a in actions) if (a.primary || a.approval) a];
    final more = <(IconData, String, bool, VoidCallback)>[
      for (final a in actions)
        if (!a.primary && !a.approval) (a.icon, a.label, a.danger, () => run(a)),
      if (mayDelete) (Icons.delete_outline, 'Delete', true, () => delete()),
    ];
    final buttons = <Widget>[
      for (var i = 0; i < shown.length; i++)
        !mayEdit && i == 0
            ? ElevatedButton.icon(onPressed: () => run(shown[i]), icon: Icon(shown[i].icon, size: 16), label: Text(shown[i].label))
            : OutlinedButton.icon(
                style: shown[i].danger ? OutlinedButton.styleFrom(foregroundColor: AppColors.red) : null,
                onPressed: () => run(shown[i]),
                icon: Icon(shown[i].icon, size: 16),
                label: Text(shown[i].label)),
      if (more.isNotEmpty)
        PopupMenuButton<int>(
          key: const Key('record-more'),
          tooltip: 'More actions',
          position: PopupMenuPosition.under,
          onSelected: (i) => more[i].$4(),
          itemBuilder: (context) => [
            for (var i = 0; i < more.length; i++)
              PopupMenuItem<int>(
                value: i,
                child: Row(children: [
                  Icon(more[i].$1, size: 17, color: more[i].$3 ? AppColors.red : AppColors.textSoft),
                  const SizedBox(width: 10),
                  Text(more[i].$2, style: more[i].$3 ? TextStyle(color: AppColors.red) : null),
                ]),
              ),
          ],
          // Drawn as a real button so it lines up with its neighbours; the
          // menu button takes the tap.
          child: IgnorePointer(
            child: OutlinedButton.icon(
              onPressed: () {},
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.expand_more, size: 17),
              label: const Text('More'),
            ),
          ),
        ),
      if (mayEdit)
        ElevatedButton.icon(
          onPressed: () => showEntityForm(context, store, def, existing: rec),
          icon: const Icon(Icons.edit_outlined, size: 15),
          label: const Text('Edit'),
        ),
    ];

    return LayoutBuilder(builder: (context, box) {
      final compact = box.maxWidth < 760;
      final name = Text(title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: compact ? 20 : 24, fontWeight: FontWeight.w600, height: 1.25, color: AppColors.text));
      final identity = Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (def.id == 'users') ...[
          CircleAvatar(
            radius: 29,
            backgroundColor: AppColors.blue100,
            child: Text(initials(title),
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: AppColors.blue600)),
          ),
          const SizedBox(width: 16),
        ],
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (compact || badge == null) ...[
              name,
              if (badge != null) ...[const SizedBox(height: 6), badge],
            ] else
              Row(children: [Flexible(child: name), const SizedBox(width: 10), badge]),
            if (subtitle.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(subtitle, style: TextStyle(fontSize: 13, height: 1.4, color: AppColors.textSoft)),
              ),
          ]),
        ),
      ]);
      final actionRow = Wrap(spacing: 8, runSpacing: 8, alignment: compact ? WrapAlignment.start : WrapAlignment.end, children: buttons);
      if (compact) {
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          identity,
          if (buttons.isNotEmpty) ...[const SizedBox(height: 12), actionRow],
        ]);
      }
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: identity),
        if (buttons.isNotEmpty) ...[
          const SizedBox(width: 12),
          ConstrainedBox(constraints: BoxConstraints(maxWidth: box.maxWidth * 0.6), child: actionRow),
        ],
      ]);
    });
  }

  /// Sections that open and close, each with its own Edit, as on an HRMS
  /// employee profile.
  Widget _details(Rec rec, bool mayEdit) {
    // A name column with the code as its sub-line already shows that code.
    final subKeys = {for (final f in widget.def.fields) if (f.inDetail && f.subKey != null) f.subKey!};
    final title = widget.def.titleOf(rec);
    final subtitle = widget.def.subtitleOf(rec);
    final headerHasStatus = rec['status'] is String && (rec['status'] as String).isNotEmpty;
    final fields = widget.def.fields.where((f) {
      if (!f.inDetail || subKeys.contains(f.key)) return false;
      if (f.key == 'status' && f.compute == null && headerHasStatus) return false; // badge in header
      if (f.key == widget.def.codeKey && title.contains('${rec[f.key]}')) return false; // id in title
      final txt = f.text(rec);
      if (f.type != FT.badge && f.type != FT.longText && f.key != 'status') {
        if (txt == title || txt == subtitle || (f.strong && title.contains(txt))) return false; // already in the header
      }
      return true;
    }).toList();

    const figures = {FT.number, FT.money, FT.decimal, FT.percent, FT.progress, FT.date};
    final groups = <(String, List<FieldDef>)>[
      ('${widget.def.singular} Details', [for (final f in fields) if (!figures.contains(f.type) && f.type != FT.longText) f]),
      ('Figures & Dates', [for (final f in fields) if (figures.contains(f.type)) f]),
      ('Description', [for (final f in fields) if (f.type == FT.longText) f]),
    ].where((g) => g.$2.isNotEmpty).toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final (name, list) in groups)
        WmsAccordion(
          key: ValueKey('section-$name'),
          title: name,
          initiallyExpanded: true,
          trailing: mayEdit && list.any((f) => f.inForm && f.compute == null && !f.secret)
              ? TextButton.icon(
                  onPressed: () => showEntityForm(context, widget.store, widget.def,
                      existing: rec, only: {for (final f in list) f.key}),
                  icon: const Icon(Icons.edit_outlined, size: 14),
                  label: const Text('Edit'),
                )
              : null,
          // Full width, or the accordion centres a short row.
          child: SizedBox(width: double.infinity, child: _grid(rec, list)),
        ),
    ]);
  }

  Widget _grid(Rec rec, List<FieldDef> fields) {
    return LayoutBuilder(builder: (c, box) {
      final cols = box.maxWidth >= 760 ? 3 : (box.maxWidth >= 300 ? 2 : 1);
      final w = (box.maxWidth - 16.0 * (cols - 1)) / cols;
      return Wrap(spacing: 16, runSpacing: 16, children: [
        for (final f in fields)
          SizedBox(
            width: f.type == FT.longText ? box.maxWidth : w,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textFaint)),
              const SizedBox(height: 4),
              if (const {'', '\u2014', '-'}.contains(f.text(rec).trim()))
                Text('Not set', style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: AppColors.textFaint))
              else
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
