import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/main.dart';
import 'package:petcare/view/home_page.dart';

import 'catalog_fixture.dart';
import 'package:petcare/view/schedule_page.dart';

Future<void> openSchedule(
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
  await tester.tap(find.text('Jadwal').last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Form memvalidasi, menambah, mengedit, menyelesaikan, dan menghapus jadwal',
    (tester) async {
      await openSchedule(tester);
      expect(find.text('Milo'), findsOneWidget);
      await tester.tap(find.byKey(const Key('add-schedule')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('save-schedule')));
      await tester.pumpAndSettle();
      expect(find.text('Isi nama hewan terlebih dahulu.'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('schedule-pet-name')),
        'Luna',
      );
      await tester.tap(find.byKey(const Key('save-schedule')));
      await tester.pumpAndSettle();

      final vm = tester
          .widget<SchedulePage>(find.byType(SchedulePage))
          .viewModel;
      final saved = vm.schedules.singleWhere((s) => s.petName == 'Luna');
      expect(vm.schedules.length, 3);
      final menu = find.byKey(ValueKey('schedule-menu-${saved.id}'));
      await tester.ensureVisible(menu);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit jadwal'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('schedule-pet-name')))
            .controller!
            .text,
        'Luna',
      );
      await tester.enterText(
        find.byKey(const Key('schedule-pet-name')),
        'Luna baru',
      );
      await tester.tap(find.byKey(const Key('save-schedule')));
      await tester.pumpAndSettle();
      expect(vm.schedules.length, 3);
      expect(
        vm.schedules.singleWhere((s) => s.id == saved.id).petName,
        'Luna baru',
      );

      final complete = find.byKey(ValueKey('schedule-complete-${saved.id}'));
      await tester.ensureVisible(complete);
      await tester.tap(complete);
      await tester.pumpAndSettle();
      expect(find.text('Luna baru'), findsNothing);
      await tester.ensureVisible(
        find.byKey(const Key('schedule-filter-completed')),
      );
      await tester.tap(find.byKey(const Key('schedule-filter-completed')));
      await tester.pumpAndSettle();
      expect(find.text('Luna baru'), findsOneWidget);

      ScaffoldMessenger.of(
        tester.element(find.byType(SchedulePage)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      final select = find.byKey(const Key('select-schedules'));
      await tester.ensureVisible(select);
      await tester.tap(select);
      await tester.pumpAndSettle();
      final circle = find.byKey(ValueKey('schedule-select-${saved.id}'));
      await Scrollable.ensureVisible(tester.element(circle), alignment: 0.4);
      await tester.pumpAndSettle();
      await tester.tap(circle);
      await tester.pumpAndSettle();
      expect(vm.schedules.length, 3);
      final delete = find.byKey(const Key('delete-selected-schedules'));
      await tester.ensureVisible(delete);
      await tester.tap(delete);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal').last);
      await tester.pumpAndSettle();
      expect(vm.schedules.length, 3);
      await tester.tap(delete);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-delete-schedules')));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada perawatan selesai'), findsOneWidget);
      expect(vm.schedules.length, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Pilih semua dapat dibatalkan dan hanya menghapus setelah konfirmasi',
    (tester) async {
      await openSchedule(tester, width: 320, scale: 1.25);
      final vm = tester
          .widget<SchedulePage>(find.byType(SchedulePage))
          .viewModel;
      ScaffoldMessenger.of(
        tester.element(find.byType(SchedulePage)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      final select = find.byKey(const Key('select-schedules'));
      await tester.ensureVisible(select);
      await tester.tap(select);
      await tester.pumpAndSettle();
      final all = find.byKey(const Key('select-all-schedules'));
      final delete = find.byKey(const Key('delete-selected-schedules'));
      await tester.ensureVisible(all);
      await tester.tap(all);
      await tester.pumpAndSettle();
      expect(find.text('Hapus (2)'), findsOneWidget);
      expect(vm.schedules.length, 2);

      await tester.tap(all);
      await tester.pumpAndSettle();
      expect(find.text('Hapus (0)'), findsOneWidget);

      await tester.tap(all);
      await tester.pumpAndSettle();
      await tester.ensureVisible(delete);
      await tester.tap(delete);
      await tester.pumpAndSettle();
      expect(find.text('Hapus 2 jadwal?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-delete-schedules')));
      await tester.pumpAndSettle();
      expect(vm.schedules, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Jadwal dan form tetap terbaca pada layar sempit dan teks besar',
    (tester) async {
      await openSchedule(tester, width: 320, scale: 1.4);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('add-schedule')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('schedule-pet-name')),
        'Kucing kesayangan',
      );
      await tester.ensureVisible(find.byKey(const Key('schedule-date')));
      await tester.tap(find.byKey(const Key('schedule-date')));
      await tester.pumpAndSettle();
      expect(find.text('Pilih tanggal perawatan'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('schedule-time')));
      await tester.tap(find.byKey(const Key('schedule-time')));
      await tester.pumpAndSettle();
      expect(find.text('Pilih jam perawatan'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('schedule-reminder')));
      expect(
        find.text('Pengingat dijadwalkan pada perangkat ini.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Beranda memiliki pintasan jadwal dan lima tab dapat dibuka', (
    tester,
  ) async {
    await openSchedule(tester);
    await tester.tap(find.text('Beranda').last);
    await tester.pumpAndSettle();
    final shortcut = find.byKey(const Key('home-schedule-shortcut'));
    await tester.ensureVisible(shortcut);
    await tester.tap(shortcut);
    await tester.pumpAndSettle();
    expect(find.text('Jadwal perawatan'), findsOneWidget);
    final bar = tester.widget<BottomNavigationBar>(
      find.byType(BottomNavigationBar),
    );
    expect(bar.items.map((tab) => tab.label), [
      'Beranda',
      'Panduan',
      'Jadwal',
      'Tanya',
      'Profil',
    ]);
    await tester.tap(find.text('Tanya').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('petcare-chat-input')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
