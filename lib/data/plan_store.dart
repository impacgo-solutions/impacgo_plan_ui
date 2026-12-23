import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import 'erp_map.dart';
import 'plan_core.dart';
import 'plan_entities.dart';
import 'plan_ext_seed.dart';
import 'plan_seed.dart';

/// Planning thresholds read by computed columns (capacity status, stock
/// status...). Kept static so a column definition can read the current
/// Planning Settings without holding a reference to the store.
class PlanSettings {
  static double nearCapacityPct = 85;
  static double overloadPct = 90;
  static double lowAccuracyPct = 75;
}

/// All Plan data in memory: every entity list, comments, attachments,
/// notifications, settings and the signed-in session. Screens read from it
/// and call its methods; every change is audited and, where the Integration
/// Master Blueprint says another module must hear about it, published as an
/// outbound integration event.
class PlanStore extends ChangeNotifier {
  PlanStore() {
    _d.addAll(buildSeed());
    _d.addAll(buildExtSeed());
    enrichSeed(_d);
    settings.addAll(defaultSettings());
    rbac.addAll(defaultRbac());
    kRoles
      ..clear()
      ..addAll(kBuiltInRoles);
    notifications.addAll(seedNotifications());
    _syncSettings();
  }

  final Map<String, List<Rec>> _d = {};
  final Map<String, List<Rec>> _comments = {};
  final Map<String, List<Rec>> _timeline = {};
  final Map<String, List<Rec>> _attachments = {};
  final Map<String, dynamic> settings = {};
  final List<Rec> rbac = [];
  final List<Rec> notifications = [];

  bool signedIn = false;
  String userName = 'Anita Deshmukh';
  String userRole = 'Supply Chain Manager';
  String company = kCompanies[0];
  String plant = kPlants[1];

  // ── session ────────────────────────────────────────────────────────────
  /// Signs in as the user with this work email, so their role applies. Any
  /// other email gets the demo administrator. Returns why sign-in was
  /// refused, else null. No password is checked: the demo has no server.
  String? signIn(String email) {
    final match = list('users').where((u) => '${u['email']}'.toLowerCase() == email.trim().toLowerCase());
    final user = match.isEmpty ? null : match.first;
    if (user != null && user['status'] == 'Inactive') return 'This account is switched off.';
    userName = user == null ? 'Anita Deshmukh' : '${user['name']}';
    userRole = user == null ? 'Supply Chain Manager' : '${user['role']}';
    signedIn = true;
    audit('Signed in', 'IMPACGO Plan', 'Authentication');
    notifyListeners();
    return null;
  }

  void signOut() {
    signedIn = false;
    notifyListeners();
  }

  void switchScope(String c, String p) {
    company = c;
    plant = p;
    audit('Switched scope', '$c / $p', 'Administration');
    notifyListeners();
  }

  // ── reads ──────────────────────────────────────────────────────────────
  List<Rec> list(String entity) => _d[entity] ?? const [];

  Rec? find(String entity, String code) {
    final def = entityDefs[entity];
    final key = def?.codeKey ?? 'code';
    for (final r in list(entity)) {
      if (r[key] == code) return r;
    }
    return null;
  }

  int count(String entity, {bool Function(Rec r)? where}) =>
      where == null ? list(entity).length : list(entity).where(where).length;

  int countStatus(String entity, String status) => count(entity, where: (r) => r['status'] == status);

  /// Every record waiting for a decision, across all planning entities.
  List<PendingItem> pendingApprovals() {
    final out = <PendingItem>[];
    for (final def in entityDefs.values) {
      if (def.approvalLabel == null) continue;
      for (final r in list(def.id)) {
        if (r['status'] == 'Pending Approval') out.add(PendingItem(def, r));
      }
    }
    out.sort((a, b) => '${a.rec['due'] ?? a.rec['requiredBy'] ?? a.rec['dueDate'] ?? ''}'
        .compareTo('${b.rec['due'] ?? b.rec['requiredBy'] ?? b.rec['dueDate'] ?? ''}'));
    return out;
  }

  int get openExceptions => count('exceptions', where: (r) => r['status'] != 'Resolved');
  int get openShortages => count('shortages', where: (r) => r['status'] == 'Open');

  // ── writes ─────────────────────────────────────────────────────────────
  String nextCode(String entity) {
    final def = entityDefs[entity]!;
    final key = def.codeKey;
    var max = 0;
    for (final r in list(entity)) {
      final m = RegExp(r'(\d+)$').firstMatch('${r[key] ?? ''}');
      if (m != null) {
        final n = int.parse(m.group(1)!);
        if (n > max) max = n;
      }
    }
    final width = list(entity).isEmpty ? 3 : '${list(entity).first[key]}'.replaceAll(RegExp(r'^\D*'), '').length.clamp(3, 6);
    return '${def.prefix}${(max + 1).toString().padLeft(width, '0')}';
  }

  Rec add(String entity, Rec rec, {String? note}) {
    final def = entityDefs[entity]!;
    final r = Rec.from(rec);
    r[def.codeKey] ??= nextCode(entity);
    if (r[def.codeKey] is String && (r[def.codeKey] as String).trim().isEmpty) r[def.codeKey] = nextCode(entity);
    _d.putIfAbsent(entity, () => []).insert(0, r);
    _log(entity, r, note ?? 'Record created');
    audit('Created ${def.singular}', def.titleOf(r), def.module);
    notifyListeners();
    return r;
  }

  void update(String entity, String code, Rec patch, {String? note}) {
    final def = entityDefs[entity]!;
    final r = find(entity, code);
    if (r == null) return;
    r.addAll(patch);
    _log(entity, r, note ?? 'Details updated');
    audit(note ?? 'Updated ${def.singular}', def.titleOf(r), def.module);
    notifyListeners();
  }

  void remove(String entity, String code) {
    final def = entityDefs[entity]!;
    final r = find(entity, code);
    if (r == null) return;
    _d[entity]!.remove(r);
    audit('Deleted ${def.singular}', def.titleOf(r), def.module);
    notifyListeners();
  }

  /// Status change + timeline + audit, optionally publishing an event.
  void setStatus(String entity, String code, String status,
      {String? note, String? event, String? target, String? api, Rec? patch}) {
    final def = entityDefs[entity]!;
    final r = find(entity, code);
    if (r == null) return;
    r['status'] = status;
    if (patch != null) r.addAll(patch);
    final msg = note ?? 'Status changed to $status';
    _log(entity, r, msg);
    audit(msg, def.titleOf(r), def.module);
    if (event != null) {
      emit(event, target ?? 'Make', doc: '${r[def.codeKey]}', api: api);
    }
    notifyListeners();
  }

  // ── integration events (Integration Master Blueprint §17-23) ──────────
  /// Publishes an outbound event. It is accepted straight away and moves
  /// RECEIVED -> PROCESSING -> SUCCESS like the real queue does.
  Rec emit(String name, String target, {required String doc, String? api, String source = 'Plan'}) {
    final seq = list('events').length + 1;
    final id = 'EVT-${(20000 + seq).toString()}';
    final rec = <String, dynamic>{
      'code': id,
      'event': name,
      'direction': 'Outbound',
      'source': source,
      'target': target,
      'document': doc,
      'endpoint': api ?? ErpApi.defaultFor(target),
      'idempotencyKey': '$doc-$name'.replaceAll(' ', ''),
      'attempts': 1,
      'status': 'Processing',
      'time': DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
      'correlationId': 'CORR-${DateTime.now().millisecondsSinceEpoch % 1000000}',
      'error': '',
    };
    _d.putIfAbsent('events', () => []).insert(0, rec);
    Timer(const Duration(milliseconds: 1400), () {
      if (rec['status'] == 'Processing') {
        rec['status'] = 'Success';
        notifyListeners();
      }
    });
    return rec;
  }

  void retryEvent(String code) {
    final r = find('events', code);
    if (r == null) return;
    r['status'] = 'Processing';
    r['attempts'] = numOf(r['attempts']) + 1;
    r['error'] = '';
    audit('Retried event', code, 'Integration Hub');
    notifyListeners();
    Timer(const Duration(milliseconds: 1400), () {
      if (r['status'] == 'Processing') {
        r['status'] = 'Success';
        notifyListeners();
      }
    });
  }

  // ── MRP ────────────────────────────────────────────────────────────────
  Rec startMrpRun({required String horizon, required bool regenerative, required bool useForecast}) {
    final run = add('mrpRuns', {
      'date': dOff(0),
      'horizon': horizon,
      'itemsPlanned': 12,
      'shortagesFound': 0,
      'runBy': userName,
      'mode': regenerative ? 'Regenerative' : 'Net change',
      'status': 'Running',
    }, note: 'MRP run started');
    final code = run['code'] as String;
    Timer(const Duration(milliseconds: 2400), () {
      final shortages = openShortages;
      setStatus('mrpRuns', code, 'Completed',
          note: 'MRP run completed', patch: {'shortagesFound': shortages});
      pushNotification('MRP run $code completed', '$shortages material shortages found for the planning horizon.', 'mrp');
    });
    return run;
  }

  // ── comments / timeline / attachments ─────────────────────────────────
  String _k(String entity, Object? code) => '$entity:$code';

  List<Rec> commentsOf(String entity, String code) => _comments[_k(entity, code)] ?? const [];
  List<Rec> timelineOf(String entity, String code) => _timeline[_k(entity, code)] ?? const [];
  List<Rec> attachmentsOf(String entity, String code) => _attachments[_k(entity, code)] ?? const [];

  void addComment(String entity, String code, String text) {
    _comments.putIfAbsent(_k(entity, code), () => []).add({
      'by': userName,
      'when': DateFormat('yyyy-MM-dd').format(DateTime.now()),
      'text': text,
    });
    _log(entity, {entityDefs[entity]!.codeKey: code}, 'Comment added');
    notifyListeners();
  }

  void addAttachment(String entity, String code, String name, String meta) {
    _attachments.putIfAbsent(_k(entity, code), () => []).add({'name': name, 'meta': meta});
    _log(entity, {entityDefs[entity]!.codeKey: code}, 'Attachment uploaded: $name');
    notifyListeners();
  }

  void _log(String entity, Rec r, String what) {
    final def = entityDefs[entity]!;
    _timeline.putIfAbsent(_k(entity, r[def.codeKey]), () => []).insert(0, {
      'title': what,
      'when': '${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())} · $userName',
    });
  }

  void audit(String action, String entityLabel, String module) {
    _d.putIfAbsent('audit', () => []).insert(0, {
      'code': 'AL-${(9000 + list('audit').length + 1)}',
      'ts': DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
      'actor': userName,
      'action': action,
      'entity': entityLabel,
      'module': module,
      'ip': '103.21.9.44',
    });
  }

  // ── notifications ──────────────────────────────────────────────────────
  void pushNotification(String title, String body, String view) {
    notifications.insert(0, {
      'id': 'N${notifications.length + 1}',
      'title': title,
      'body': body,
      'time': 'Just now',
      'read': false,
      'view': view,
    });
    notifyListeners();
  }

  int get unreadNotifications => notifications.where((n) => n['read'] != true).length;

  void markNotificationsRead() {
    for (final n in notifications) {
      n['read'] = true;
    }
    notifyListeners();
  }

  void markRead(String id) {
    for (final n in notifications) {
      if (n['id'] == id) n['read'] = true;
    }
    notifyListeners();
  }

  void clearReadNotifications() {
    notifications.removeWhere((n) => n['read'] == true);
    notifyListeners();
  }

  void dismissNotification(String id) {
    notifications.removeWhere((n) => n['id'] == id);
    notifyListeners();
  }

  // ── settings ───────────────────────────────────────────────────────────
  void saveSettings(Map<String, dynamic> patch) {
    settings.addAll(patch);
    _syncSettings();
    audit('Updated planning settings', 'Planning Settings', 'Planning Settings');
    notifyListeners();
  }

  void _syncSettings() {
    PlanSettings.nearCapacityPct = dblOf(settings['nearCapacityPct']);
    PlanSettings.overloadPct = dblOf(settings['overloadPct']);
    PlanSettings.lowAccuracyPct = dblOf(settings['lowAccuracyPct']);
  }

  void setRbac(String role, int col, String value) {
    for (final r in rbac) {
      if (r['role'] == role) {
        final vals = List<String>.from(r['vals'] as List);
        vals[col] = value;
        r['vals'] = vals;
      }
    }
    audit('Changed permission', '$role · ${kRbacCols[col]} → $value', 'Administration');
    notifyListeners();
  }

  // ── roles ──────────────────────────────────────────────────────────────
  String? _roleNameError(String name, {String? current}) {
    if (name.isEmpty) return 'Enter the role name';
    final taken = rbac.any((r) => r['role'] != current && '${r['role']}'.toLowerCase() == name.toLowerCase());
    return taken ? "A role named '$name' already exists" : null;
  }

  /// Adds a custom role; returns why not, or null when done.
  String? createRole(String name, {String description = '', String? copyFrom}) {
    name = name.trim();
    final error = _roleNameError(name);
    if (error != null) return error;
    final source = rbac.where((r) => r['role'] == copyFrom);
    rbac.add({
      'role': name,
      'desc': description.trim(),
      'custom': true,
      'vals': source.isEmpty ? List.filled(kRbacCols.length, 'N') : List<String>.from(source.first['vals'] as List),
    });
    kRoles.add(name);
    audit('Created role', name, 'Administration');
    notifyListeners();
    return null;
  }

  /// Saves an edited role; renaming a custom role moves its users with it.
  String? updateRole(String role, {String? name, String description = '', required List<String> vals}) {
    final r = rbac.firstWhere((r) => r['role'] == role);
    final next = r['custom'] == true ? (name ?? role).trim() : role;
    final error = _roleNameError(next, current: role);
    if (error != null) return error;
    r['vals'] = List<String>.from(vals);
    r['desc'] = description.trim();
    if (next != role) {
      r['role'] = next;
      if (userRole == role) userRole = next;
      kRoles[kRoles.indexOf(role)] = next;
      for (final u in list('users')) {
        if (u['role'] == role) u['role'] = next;
      }
    }
    audit('Changed permissions', next, 'Administration');
    notifyListeners();
    return null;
  }

  /// Built-in roles and roles that still have users stay.
  String? deleteRole(String role) {
    if (kBuiltInRoles.contains(role)) return "'$role' is a built-in role and cannot be deleted";
    final users = list('users').where((u) => u['role'] == role).length;
    if (users > 0) return 'Give the $users ${users == 1 ? 'person' : 'people'} with this role another role first';
    rbac.removeWhere((r) => r['role'] == role);
    kRoles.remove(role);
    audit('Deleted role', role, 'Administration');
    notifyListeners();
    return null;
  }

  void touch() => notifyListeners();
}

class PendingItem {
  final EntityDef def;
  final Rec rec;
  PendingItem(this.def, this.rec);
}
