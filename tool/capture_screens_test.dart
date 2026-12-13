import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/main.dart';
import 'package:petcare/view/home_page.dart';

import '../test/catalog_fixture.dart';
import 'package:petcare/view/guide_pages.dart';
import 'package:petcare/view/schedule_form_page.dart';

void main() {
  testWidgets('Ekspor layar PetCare UAS UI', (tester) async {
    var sdk = File(Platform.resolvedExecutable).parent;
    while (!Directory(
      '${sdk.path}/bin/cache/artifacts/material_fonts',
    ).existsSync()) {
      if (sdk.parent.path == sdk.path) {
        throw StateError(
          'Jalankan melalui flutter test agar SDK dapat ditemukan.',
        );
      }
      sdk = sdk.parent;
    }
    final fontPath = '${sdk.path}/bin/cache/artifacts/material_fonts';
    await tester.runAsync(() async {
      final roboto = FontLoader('Roboto');
      for (final face in ['regular', 'medium', 'bold']) {
        roboto.addFont(
          File(
            '$fontPath/roboto-$face.ttf',
          ).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
        );
      }
      await roboto.load();
      final fallback = FontLoader('Ahem')
        ..addFont(
          File(
            '$fontPath/roboto-regular.ttf',
          ).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
        );
      await fallback.load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(
          File(
            '$fontPath/materialicons-regular.otf',
          ).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
        );
      await icons.load();
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: const PetCareApp(
          home: PetCareShell(guideRepository: AssetGuideRepository()),
        ),
      ),
    );
    await tester.runAsync(() async {
      await rootBundle.loadString('assets/data/guides.json');
    });
    await tester.pumpAndSettle();
    final context = tester.element(find.text('PetCare'));
    await tester.runAsync(() async {
      for (final image in ['cat', 'dog', 'rabbit', 'bird']) {
        if (!context.mounted) return;
        await precacheImage(AssetImage('assets/images/$image.jpg'), context);
      }
    });
    await tester.pumpAndSettle();

    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      final boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        final file = File('docs/screenshots/$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes.buffer.asUint8List());
        image.dispose();
      });
    }

    await capture('beranda');
    await tester.tap(find.text('Kucing'));
    await tester.pumpAndSettle();
    await capture('panduan');
    final vertical = find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(
      find.text('Cara menyikat bulu kucing'),
      180,
      scrollable: vertical,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cara menyikat bulu kucing'));
    await tester.pumpAndSettle();
    await capture('detail');
    await tester.scrollUntilVisible(
      find.text('Catatan'),
      200,
      scrollable: vertical,
    );
    await tester.pumpAndSettle();
    await capture('detail-langkah');
    Navigator.of(tester.element(find.byType(GuideDetailPage))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beranda').last);
    await tester.pumpAndSettle();
    final avatar = find.byKey(const Key('home-open-profile'));
    await tester.ensureVisible(avatar);
    await tester.pumpAndSettle();
    await tester.tap(avatar);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-open-about')));
    await tester.pumpAndSettle();
    await capture('tentang');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jadwal').last);
    await tester.pumpAndSettle();
    await capture('jadwal');
    await tester.tap(find.byKey(const Key('schedule-filter-completed')));
    await tester.pumpAndSettle();
    await capture('jadwal-kosong');
    await tester.tap(find.byKey(const Key('add-schedule')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('schedule-pet-name')), 'Milo');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await capture('tambah-jadwal');
    await tester.ensureVisible(find.byKey(const Key('schedule-reminder')));
    await tester.pumpAndSettle();
    await capture('tambah-jadwal-pengingat');
    Navigator.of(tester.element(find.byType(ScheduleFormPage))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('schedule-notification-history')));
    await tester.pumpAndSettle();
    await capture('notifikasi');
    await tester.tap(find.byKey(const ValueKey('history-entry-history-milo')));
    await tester.pumpAndSettle();
    await capture('notifikasi-detail');
    await tester.tap(find.byKey(const Key('close-history-detail')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('history-mark-all-read')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('history-filter-unread')));
    await tester.pumpAndSettle();
    await capture('notifikasi-sudah-dibaca');
    await tester.tap(find.byKey(const Key('history-filter-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('history-actions')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus semua riwayat'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-clear-history')));
    await tester.pumpAndSettle();
    await capture('notifikasi-kosong');
    expect(tester.takeException(), isNull);
  });
}
