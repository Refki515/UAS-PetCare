import 'dart:async';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/data/petcare_chat_service.dart';
import 'package:petcare/view/petcare_chat_page.dart';

void main() {
  test('Kegagalan App Check, kuota, dan panggilan lambat dibedakan', () {
    expect(
      petCareChatFailureMessage(
        FirebaseException(plugin: 'firebase_app_check', code: 'unknown'),
      ),
      contains('Verifikasi App Check gagal'),
    );
    expect(
      petCareChatFailureMessage(FirebaseAIException('Invalid App Check token')),
      contains('Verifikasi App Check gagal'),
    );
    expect(
      petCareChatFailureMessage(FirebaseAIException('Quota exceeded')),
      contains('Kuota Gemini'),
    );
    expect(
      petCareChatFailureMessage(TimeoutException('Timeout')),
      contains('terlalu lama'),
    );
  });

  test(
    'Tampilkan jawaban perawatan dan gunakan pesan tetap untuk topik lain',
    () {
      expect(
        readPetCareReply('{"topic":"care","answer":"Sikat bulunya perlahan."}'),
        'Sikat bulunya perlahan.',
      );
      expect(
        readPetCareReply('{"topic":"other","answer":"Teks di luar topik"}'),
        petCareScopeReply,
      );
      expect(
        readPetCareReply('{"topic":"vet","answer":"Teks tentang obat"}'),
        petCareVetReply,
      );
      expect(
        () => readPetCareReply('{"topic":"unknown","answer":"Teks"}'),
        throwsFormatException,
      );
    },
  );

  testWidgets('Kirim dan coba ulang pesan yang sama pada layar sempit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PetCareChatPage(
            reply: (messages) async {
              expect(messages.length, 1);
              expect(messages.last.text, 'Cara menyikat bulu kucing?');
              if (++calls == 1) throw const FormatException('Offline');
              return 'Sikat perlahan searah bulu.';
            },
          ),
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('petcare-chat-input')),
      'Cara menyikat bulu kucing?',
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Kirim pesan'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Balasan Gemini kosong atau formatnya tidak sesuai. Coba lagi.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Sikat perlahan searah bulu.'), findsOneWidget);
    expect(calls, 2);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Mulai chat baru'));
    await tester.pumpAndSettle();
    expect(find.text(petCareGreeting), findsOneWidget);
    expect(find.text('Sikat perlahan searah bulu.'), findsNothing);
  });
}
