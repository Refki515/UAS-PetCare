import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  rootBundle.clear();
  await tester.pumpWidget(
    const PetCareApp(
      home: PetCareShell(guideRepository: AssetGuideRepository()),
    ),
  );
  await tester.runAsync(() => rootBundle.loadString('assets/data/guides.json'));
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

      await tester.tap(find.byKey(ValueKey('schedule-menu-${saved.id}')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus jadwal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal').last);
      await tester.pumpAndSettle();
      expect(find.text('Luna baru'), findsOneWidget);
      await tester.tap(find.byKey(ValueKey('schedule-menu-${saved.id}')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus jadwal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus').last);
      await tester.pumpAndSettle();
      expect(find.text('Belum ada perawatan selesai'), findsOneWidget);
      expect(vm.schedules.length, 2);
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
      'Profil',
      'Profil Hewan',
    ]);
    await tester.tap(find.text('Profil Hewan').last);
    await tester.pumpAndSettle();
    expect(find.text('Masuk untuk melihat profil hewan.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
