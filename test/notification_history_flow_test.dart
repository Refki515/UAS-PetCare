import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/main.dart';
import 'package:petcare/view/home_page.dart';

import 'catalog_fixture.dart';
import 'package:petcare/model/reminder_history.dart';
import 'package:petcare/view/notification_history_page.dart';
import 'package:petcare/view/schedule_page.dart';

Future<void> openHistoryApp(
  WidgetTester tester, {
  double width = 390,
  double scale = 1,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    const PetCareApp(
      home: PetCareShell(guideRepository: FileGuideRepository()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Lonceng membuka riwayat, detail menandai dibaca, dan badge diperbarui',
    (tester) async {
      await openHistoryApp(tester);
      expect(
        tester
            .widget<Badge>(find.byKey(const Key('notification-unread-badge')))
            .label,
        isA<Text>(),
      );
      await tester.tap(find.byKey(const Key('home-notification-history')));
      await tester.pumpAndSettle();
      expect(find.text('2 belum dibaca'), findsOneWidget);
      await tester.tap(find.byKey(const Key('history-filter-unread')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('history-entry-history-milo')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Detail pengingat'), findsOneWidget);
      expect(find.text('Belum terverifikasi'), findsWidgets);
      await tester.tap(find.byKey(const Key('close-history-detail')));
      await tester.pumpAndSettle();
      expect(find.text('1 belum dibaca'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('history-entry-history-milo')),
        findsNothing,
      );
      await tester.tap(find.byKey(const Key('history-mark-all-read')));
      await tester.pumpAndSettle();
      expect(find.text('Semua sudah dibaca'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Badge>(find.byKey(const Key('notification-unread-badge')))
            .isLabelVisible,
        isFalse,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Simulasi dari jadwal muncul di riwayat dan tetap ada setelah jadwal dihapus',
    (tester) async {
      await openHistoryApp(tester);
      await tester.tap(find.text('Jadwal').last);
      await tester.pumpAndSettle();
      final menu = find.byKey(const ValueKey('schedule-menu-example-milo'));
      await tester.scrollUntilVisible(menu, 150);
      await tester.pumpAndSettle();
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simulasikan pengingat'));
      await tester.pumpAndSettle();
      expect(
        find.text('Simulasi pengingat ditambahkan ke riwayat.'),
        findsOneWidget,
      );

      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih jadwal ini'));
      await tester.pumpAndSettle();
      final deleteSelected = find.byKey(const Key('delete-selected-schedules'));
      await tester.ensureVisible(deleteSelected);
      await tester.tap(deleteSelected);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-delete-schedules')));
      await tester.pumpAndSettle();
      final schedules = tester
          .widget<SchedulePage>(find.byType(SchedulePage))
          .viewModel;
      expect(schedules.schedules.length, 1);

      await tester.tap(find.byKey(const Key('schedule-notification-history')));
      await tester.pumpAndSettle();
      final history = tester
          .widget<NotificationHistoryPage>(find.byType(NotificationHistoryPage))
          .viewModel;
      expect(history.entries.length, 4);
      final simulated = history.entries.singleWhere(
        (e) => e.source == ReminderHistorySource.simulation,
      );
      expect(simulated.schedule.id, 'example-milo');
      expect(simulated.schedule.petName, 'Milo');
      await tester.tap(find.byKey(ValueKey('history-entry-${simulated.id}')));
      await tester.pumpAndSettle();
      expect(find.text('Detail pengingat'), findsOneWidget);
      final openSchedules = find.byKey(const Key('history-open-schedules'));
      await tester.ensureVisible(openSchedules);
      await tester.tap(openSchedules);
      await tester.pumpAndSettle();
      expect(find.byType(NotificationHistoryPage), findsNothing);
      expect(find.text('Bruno'), findsOneWidget);
      expect(schedules.schedules.length, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Hapus semua memerlukan konfirmasi dan tidak menghapus jadwal', (
    tester,
  ) async {
    await openHistoryApp(tester);
    await tester.tap(find.byKey(const Key('home-notification-history')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('history-actions')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus semua riwayat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('history-entry-history-milo')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('history-actions')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus semua riwayat'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-clear-history')));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada riwayat'), findsOneWidget);
    await tester.tap(find.text('Buka jadwal'));
    await tester.pumpAndSettle();
    final schedules = tester
        .widget<SchedulePage>(find.byType(SchedulePage))
        .viewModel;
    expect(schedules.schedules.length, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Riwayat dan detail tidak meluap pada layar sempit dengan teks besar',
    (tester) async {
      await openHistoryApp(tester, width: 320, scale: 1.4);
      await tester.tap(find.byKey(const Key('home-notification-history')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final item = find.byKey(const ValueKey('history-entry-history-milo'));
      await tester.scrollUntilVisible(
        item,
        180,
        scrollable: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
      final button = find.byKey(const Key('history-open-schedules'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Jadwal perawatan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
