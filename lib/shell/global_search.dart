import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../data/plan_core.dart';
import '../data/plan_entities.dart';
import '../providers/plan_providers.dart';
import '../widgets/search_field.dart';
import 'plan_nav.dart';

class _Hit {
  final EntityDef def;
  final Rec rec;
  final int score;
  _Hit(this.def, this.rec, this.score);
}

/// Searches every planning record (items, work centres, POs, events...) and
/// opens the exact record on its own screen.
class GlobalSearchBar extends ConsumerStatefulWidget {
  final bool autofocus;
  final bool shortcut;
  final VoidCallback? onOpened;
  const GlobalSearchBar({super.key, this.autofocus = false, this.shortcut = false, this.onOpened});

  @override
  ConsumerState<GlobalSearchBar> createState() => _GlobalSearchBarState();
}

class _GlobalSearchBarState extends ConsumerState<GlobalSearchBar> {
  final _ctl = TextEditingController();
  final _link = LayerLink();
  final _portal = OverlayPortalController();
  final _fieldKey = GlobalKey();
  String _q = '';

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  List<_Hit> _search(String q) {
    final s = ref.read(planStoreProvider);
    final needle = q.trim().toLowerCase();
    if (needle.isEmpty) return const [];
    final out = <_Hit>[];
    for (final def in entityDefs.values) {
      if (def.id == 'audit') continue;
      for (final r in s.list(def.id)) {
        final title = def.titleOf(r).toLowerCase();
        final code = '${r[def.codeKey]}'.toLowerCase();
        final sub = def.subtitleOf(r).toLowerCase();
        var score = 0;
        if (code == needle) {
          score = 100;
        } else if (title.startsWith(needle) || code.startsWith(needle)) {
          score = 80;
        } else if (title.contains(needle) || code.contains(needle)) {
          score = 60;
        } else if (sub.contains(needle)) {
          score = 30;
        }
        if (score > 0 && kEntityRoutes.containsKey(def.id)) out.add(_Hit(def, r, score));
      }
    }
    out.sort((a, b) => b.score.compareTo(a.score));
    return out.take(8).toList();
  }

  void _open(_Hit h) {
    _portal.hide();
    _ctl.clear();
    setState(() => _q = '');
    openRecord(ref, h.def.id, '${h.rec[h.def.codeKey]}');
    widget.onOpened?.call();
  }

  @override
  Widget build(BuildContext context) {
    final hits = _search(_q);
    return CompositedTransformTarget(
      link: _link,
      child: TapRegion(
        groupId: this,
        onTapOutside: (_) => _portal.hide(),
        child: OverlayPortal(
          controller: _portal,
          overlayChildBuilder: (ctx) {
            final box = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
            final w = box?.size.width ?? 360;
            return CompositedTransformFollower(
              link: _link,
              targetAnchor: Alignment.bottomLeft,
              offset: const Offset(0, 6),
              child: Align(
                alignment: Alignment.topLeft,
                child: TapRegion(
                  groupId: this,
                  child: SizedBox(
                    width: w,
                    child: Material(
                      color: AppColors.card,
                      elevation: 8,
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: hits.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(children: [
                                Icon(Icons.search_off_rounded, size: 18, color: AppColors.textFaint),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text('No results for "${_q.trim()}"',
                                      style: TextStyle(color: AppColors.textSoft, fontSize: 13)),
                                ),
                              ]),
                            )
                          : ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 420),
                              child: ListView(
                                shrinkWrap: true,
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                children: [
                                  for (final h in hits)
                                    InkWell(
                                      onTap: () => _open(h),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                                        child: Row(children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                            decoration: BoxDecoration(color: AppColors.blue50, borderRadius: BorderRadius.circular(6)),
                                            child: Text(h.def.singular,
                                                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.blue600)),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                              Text(h.def.titleOf(h.rec),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                              Text(h.def.subtitleOf(h.rec),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(fontSize: 11.5, color: AppColors.textSoft)),
                                            ]),
                                          ),
                                        ]),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            );
          },
          child: SizedBox(
            key: _fieldKey,
            child: AppSearchField(
              controller: _ctl,
              autofocus: widget.autofocus,
              shortcut: widget.shortcut,
              hintText: 'Search items, work centres, POs, events…',
              onChanged: (v) {
                setState(() => _q = v);
                if (v.trim().isEmpty) {
                  _portal.hide();
                } else if (!_portal.isShowing) {
                  _portal.show();
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}
