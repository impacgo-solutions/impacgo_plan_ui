import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:impacgo_plan/app.dart';
import 'package:impacgo_plan/providers/plan_providers.dart';
import 'package:impacgo_plan/widgets/load_error_state.dart';
import 'package:impacgo_plan/widgets/loading_state.dart';
import 'package:impacgo_plan/widgets/plan/record_page.dart';
import 'package:impacgo_plan/widgets/screen_loader.dart';

Future<ProviderContainer> boot(WidgetTester t) async {
  t.view.physicalSize = const Size(1440, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final c = ProviderContainer();
  addTearDown(c.dispose);
  c.read(planStoreProvider).signIn('Anita Deshmukh');
  await t.pumpWidget(UncontrolledProviderScope(container: c, child: const PlanApp()));
  return c;
}

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  testWidgets('skeleton, then the screen', (t) async {
    await boot(t);
    expect(find.byType(LoadingState), findsOneWidget);
    await settle(t);
    expect(find.byType(LoadingState), findsNothing);
    expect(find.text('Waiting for your decision'), findsOneWidget);
  });

  testWidgets('failed load shows Retry and recovers', (t) async {
    final c = await boot(t);
    await settle(t);
    c.read(simulateLoadErrorProvider.notifier).state = true;
    c.read(currentViewProvider.notifier).state = 'demand';
    await settle(t);
    expect(find.byType(LoadErrorState), findsOneWidget);
    await t.tap(find.text('Retry'));
    await settle(t);
    expect(find.byType(LoadErrorState), findsNothing);
    expect(find.text('Demand Signals'), findsOneWidget);
  });

  testWidgets('every pending to-do opens its record', (t) async {
    final c = await boot(t);
    await settle(t);
    final items = c.read(planStoreProvider).pendingApprovals().take(5).toList();
    for (final i in items) {
      c.read(currentViewProvider.notifier).state = 'workspace';
      await settle(t);
      final title = i.def.titleOf(i.rec);
      final sub = '${i.def.approvalLabel} · ${i.def.subtitleOf(i.rec)}';
      await t.ensureVisible(find.text(sub).first);
      await t.tap(find.text(sub).first);
      await settle(t);
      // A nested screen, not a pop-up; Back returns to the to-do list.
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(RecordPage), findsOneWidget, reason: '${i.def.id} $title did not open');
      await t.tap(find.byKey(const Key('record-back')));
      await settle(t);
      expect(find.byType(RecordPage), findsNothing);
      expect(c.read(currentViewProvider), 'workspace');
      expect(find.text(sub), findsWidgets);
    }
  });

  testWidgets('a list row opens a nested screen and Back keeps the tab', (t) async {
    final c = await boot(t);
    await settle(t);
    c.read(currentViewProvider.notifier).state = 'exceptions';
    await settle(t);
    final row = c.read(planStoreProvider).list('exceptions').first;
    await t.tap(find.text('${row['code']}').first);
    await settle(t);
    expect(find.byType(RecordPage), findsOneWidget);
    expect(find.byKey(const Key('record-path')), findsOneWidget);
    await t.tap(find.byKey(const Key('record-back')));
    await settle(t);
    expect(find.byType(RecordPage), findsNothing);
    expect(find.text('${row['code']}'), findsWidgets);

    await t.tap(find.text('${row['code']}').first);
    await settle(t);
    c.read(currentViewProvider.notifier).state = 'mrp';
    await settle(t);
    expect(find.byType(RecordPage), findsNothing);
  });

  testWidgets('refresh shows the skeleton and keeps the tab', (t) async {
    final c = await boot(t);
    await settle(t);
    c.read(currentViewProvider.notifier).state = 'demand';
    await settle(t);
    await t.tap(find.text('Seasonality'));
    await settle(t);
    final count = find.text('Seasonality').evaluate().length;
    await t.tap(find.byTooltip('Refresh'));
    await t.pump();
    expect(find.byType(LoadingState), findsOneWidget);
    await settle(t);
    expect(find.byType(LoadingState), findsNothing);
    expect(find.text('Seasonality').evaluate().length, count);
    expect(find.text('Demand Signals'), findsOneWidget);
  });

  testWidgets('sign-in asks for an email and keeps the planner name', (t) async {
    final c = await boot(t);
    c.read(planStoreProvider).signOut();
    await settle(t);
    await t.enterText(find.byKey(const Key('email')), 'abc');
    await t.enterText(find.byKey(const Key('password')), 'x');
    await t.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await settle(t);
    expect(find.text('Enter a valid email address'), findsOneWidget);
    await t.enterText(find.byKey(const Key('email')), 'demo@example.test');
    await t.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await settle(t);
    expect(c.read(planStoreProvider).userName, 'Anita Deshmukh');
    expect(find.text('Waiting for your decision'), findsOneWidget);
  });

  testWidgets('phone search takes typing at once', (t) async {
    await boot(t);
    t.view.physicalSize = const Size(400, 800);
    await settle(t);
    await t.tap(find.byTooltip('Search'));
    await settle(t);
    t.testTextInput.enterText('zzz');
    await settle(t);
    expect(find.text('No results for "zzz"'), findsOneWidget);
  });

  testWidgets('notification panel filters and marks as read', (t) async {
    final c = await boot(t);
    await settle(t);
    t.view.physicalSize = const Size(400, 800);
    await settle(t);
    await t.tap(find.byTooltip('Notifications'));
    await settle(t);
    expect(find.text('TODAY'), findsOneWidget);
    final before = c.read(planStoreProvider).unreadNotifications;
    await t.tap(find.byTooltip('Mark as read').first);
    await settle(t);
    expect(c.read(planStoreProvider).unreadNotifications, before - 1);
    await t.tap(find.textContaining('Unread ('));
    await settle(t);
    expect(find.text('Forecast awaiting approval'), findsNothing);
    await t.tap(find.byTooltip('Mark all read'));
    await settle(t);
    expect(find.text("You're all caught up"), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Ctrl+K jumps to the desktop search', (t) async {
    await boot(t);
    await settle(t);
    expect(find.text('Ctrl K'), findsOneWidget);
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyK);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await settle(t);
    expect(find.text('Ctrl K'), findsNothing);
    t.testTextInput.enterText('zzz');
    await settle(t);
    expect(find.text('No results for "zzz"'), findsOneWidget);
  });

  testWidgets('profile menu has My Profile and log out of all devices', (t) async {
    final c = await boot(t);
    await settle(t);
    await t.tap(find.byTooltip('Account'));
    await settle(t);
    await t.tap(find.text('My Profile'));
    await settle(t);
    expect(find.text('Plant / Warehouse'), findsOneWidget);
    await t.tap(find.text('Close'));
    await settle(t);
    await t.tap(find.byTooltip('Account'));
    await settle(t);
    await t.tap(find.text('Log out of all devices'));
    await settle(t);
    await t.tap(find.widgetWithText(ElevatedButton, 'Log Out'));
    await settle(t);
    expect(c.read(planStoreProvider).signedIn, isFalse);
  });

  testWidgets('notification title is never cut off', (t) async {
    final font = FontLoader('Inter')..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
    await font.load();
    await boot(t);
    await settle(t);
    for (final width in [360.0, 412.0, 651.0, 1440.0]) {
      t.view.physicalSize = Size(width, 800);
      await settle(t);
      await t.tap(find.byTooltip('Notifications'));
      await settle(t);
      final title = t.renderObject<RenderParagraph>(find.text('Notifications').last);
      expect(title.didExceedMaxLines, isFalse, reason: 'cut at $width');
      await t.tap(find.byTooltip('Close'));
      await settle(t);
    }
  });
}
