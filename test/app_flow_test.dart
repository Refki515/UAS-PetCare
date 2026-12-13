import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/main.dart';
import 'package:petcare/view/home_page.dart';

import 'catalog_fixture.dart';
import 'package:petcare/view/guide_pages.dart';

Future<void> openApp(
  WidgetTester tester, {
  double width = 360,
  double scale = 1,
}) async {
  tester.view.physicalSize = Size(width, 800);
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
  await tester.runAsync(() async {
    await rootBundle.loadString('assets/data/guides.json');
  });
  await tester.pumpAndSettle();
}

Finder verticalScroll() => find.byWidgetPredicate(
  (widget) =>
      widget is Scrollable && widget.axisDirection == AxisDirection.down,
);

void main() {
  testWidgets(
    'Avatar membuka Profil, Tentang dapat dibaca, dan filter tetap tersimpan',
    (tester) async {
      await openApp(tester, width: 320, scale: 1.4);
      await tester.tap(find.text('Panduan').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('guide-search')), 'kelinci');
      await tester.pumpAndSettle();
      expect(find.text('Semua hewan · 3 panduan'), findsOneWidget);

      await tester.tap(find.text('Beranda').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('home-open-profile')));
      await tester.pumpAndSettle();
      final bottomNav = find.byType(BottomNavigationBar);
      expect(tester.widget<BottomNavigationBar>(bottomNav).currentIndex, 3);
      expect(find.text('Masuk untuk melihat profil.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('profile-open-about')));
      await tester.pumpAndSettle();
      expect(find.text('Tentang PetCare'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('PetCare · Versi 1.0.0'),
        180,
        scrollable: verticalScroll(),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(tester.widget<BottomNavigationBar>(bottomNav).currentIndex, 3);
      await tester.tap(find.text('Panduan').last);
      await tester.pumpAndSettle();
      expect(find.text('Semua hewan · 3 panduan'), findsOneWidget);
      await tester.tap(find.text('Profil Hewan').last);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('PetCare'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Kategori, filter, detail, dan kembali mempertahankan item yang benar',
    (tester) async {
      await openApp(tester);
      await tester.ensureVisible(find.text('Kelinci'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kelinci'));
      await tester.pumpAndSettle();
      expect(find.text('Kelinci · 3 panduan'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Nutrisi'));
      await tester.pumpAndSettle();
      expect(find.text('Kelinci · 1 panduan'), findsOneWidget);
      final title = find.text('Kebutuhan rumput hay untuk kelinci');
      await tester.scrollUntilVisible(title, 180, scrollable: verticalScroll());
      await tester.pumpAndSettle();
      await tester.tap(title);
      await tester.pumpAndSettle();
      final detail = tester.widget<GuideDetailPage>(
        find.byType(GuideDetailPage),
      );
      expect(detail.guide.id, 'kelinci-hay');
      expect(find.text('Yang disiapkan'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Kelinci · 1 panduan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Detail membuka menu berbagi dengan judul dan ringkasan', (
    tester,
  ) async {
    const channel = MethodChannel('petcare/share');
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    var fail = true;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (fail) throw PlatformException(code: 'share_unavailable');
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await openApp(tester, width: 320, scale: 1.4);
    final title = find.text('Cara menyikat bulu kucing');
    await tester.scrollUntilVisible(title, 200, scrollable: verticalScroll());
    await tester.ensureVisible(title);
    await tester.pumpAndSettle();
    await tester.tap(title);
    await tester.pumpAndSettle();
    final guide = tester
        .widget<GuideDetailPage>(find.byType(GuideDetailPage))
        .guide;
    final share = find.byTooltip('Bagikan panduan');

    await tester.tap(share);
    await tester.pumpAndSettle();
    expect(
      find.text('Menu berbagi belum bisa dibuka. Coba lagi.'),
      findsOneWidget,
    );
    expect(find.byType(GuideDetailPage), findsOneWidget);
    fail = false;
    await tester.tap(share);
    await tester.pumpAndSettle();

    expect(calls, hasLength(2));
    for (final call in calls) {
      expect(call.method, 'shareText');
      expect(call.arguments, {
        'subject': guide.title,
        'text': '${guide.title}\n\n${guide.summary}',
      });
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Pencarian Beranda diteruskan ke Panduan, empty state dapat direset',
    (tester) async {
      await openApp(tester);
      await tester.enterText(find.byKey(const Key('home-search')), 'KUCING');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Semua hewan · 3 panduan'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('guide-search')),
        'tidakada123',
      );
      await tester.pumpAndSettle();
      expect(find.text('Panduan tidak ditemukan'), findsOneWidget);
      final reset = find.text('Tampilkan semua panduan');
      await tester.scrollUntilVisible(reset, 180, scrollable: verticalScroll());
      await tester.pumpAndSettle();
      await tester.tap(reset);
      await tester.pumpAndSettle();
      expect(find.text('Semua hewan · 45 panduan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final width in [320.0, 600.0]) {
    testWidgets(
      'Beranda dan detail dapat discroll pada lebar $width dengan teks besar',
      (tester) async {
        await openApp(tester, width: width, scale: 1.4);
        final title = find.text('Cara menyikat bulu kucing');
        await tester.scrollUntilVisible(
          title,
          200,
          scrollable: verticalScroll(),
        );
        await tester.pumpAndSettle();
        await tester.tap(title);
        await tester.pumpAndSettle();
        expect(
          tester.widget<GuideDetailPage>(find.byType(GuideDetailPage)).guide.id,
          'kucing-bulu',
        );
        await tester.scrollUntilVisible(
          find.text('Catatan'),
          250,
          scrollable: verticalScroll(),
        );
        await tester.pumpAndSettle();
        expect(find.text('Catatan'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
