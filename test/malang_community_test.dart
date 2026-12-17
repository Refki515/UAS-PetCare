import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/data/malang_location.dart';
import 'package:petcare/view/community_page.dart';

void main() {
  test('Batas Kota Malang menerima pusat kota dan menolak kota sekitar', () {
    final geometry =
        jsonDecode(File('assets/data/malang_boundary.json').readAsStringSync())
            as Map<String, dynamic>;
    expect(
      withinMalangBoundary(geometry, latitude: -7.977, longitude: 112.634),
      isTrue,
    );
    expect(
      withinMalangBoundary(geometry, latitude: -7.875, longitude: 112.525),
      isFalse,
    );
    expect(
      withinMalangBoundary(geometry, latitude: -8.132, longitude: 112.573),
      isFalse,
    );
  });

  testWidgets('Komunitas tidak membuka feed saat berada di luar kota', (
    tester,
  ) async {
    var checks = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: CommunityPage(
          userId: 'tester',
          authorName: 'Pengguna',
          checkLocation: () async {
            checks++;
            return false;
          },
        ),
      ),
    );
    expect(checks, 0);
    await tester.tap(find.text('Cek lokasi'));
    await tester.pumpAndSettle();
    expect(checks, 1);
    expect(
      find.text('Komunitas tersedia saat kamu berada di Kota Malang.'),
      findsOneWidget,
    );
    expect(find.text('Buat postingan'), findsNothing);
    await tester.tap(find.text('Cek ulang'));
    await tester.pumpAndSettle();
    expect(checks, 2);
  });
}
