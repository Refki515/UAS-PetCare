import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:petcare/data/guide_repository.dart';
import 'package:petcare/model/care_guide.dart';

import 'catalog_fixture.dart';

void main() {
  test('REST API memuat 15 jenis hewan dan 45 panduan dengan UTF-8', () async {
    final json = jsonDecode(readGuideFixtureJson()) as Map<String, dynamic>;
    (json['guides'] as List).first['summary'] =
        'Air bersih setiap hari – segar.';
    final body = jsonEncode(json);
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.host, 'api.github.com');
      expect(
        request.url.path,
        '/repos/Refki515/Modul-14-UAS-PetCare/contents/assets/data/guides.json',
      );
      expect(request.url.queryParameters['ref'], 'main');
      expect(request.headers['accept'], 'application/vnd.github.raw+json');
      return http.Response.bytes(utf8.encode(body), 200);
    });
    addTearDown(client.close);
    final catalog = await GuideRepository(client: client).load();
    expect(catalog.petTypes, hasLength(15));
    expect(catalog.petGroups, hasLength(4));
    expect(catalog.guides, hasLength(45));
    expect(catalog.guides.first.summary, 'Air bersih setiap hari – segar.');
  });

  test('REST API meneruskan kegagalan HTTP dan JSON yang rusak', () async {
    final responses = [
      http.Response('Service unavailable', 503),
      http.Response('{', 200),
    ];
    final client = MockClient((_) async => responses.removeAt(0));
    addTearDown(client.close);
    final repository = GuideRepository(client: client);
    await expectLater(repository.load(), throwsA(isA<http.ClientException>()));
    await expectLater(repository.load(), throwsFormatException);
  });
  test('Katalog repo berisi 45 panduan lengkap', () async {
    final text = readGuideFixtureJson();
    final catalog = parseCatalog(text);
    expect(catalog.guides.length, 45);
    expect(catalog.guides.map((guide) => guide.id).toSet().length, 45);
    expect(
      catalog.guides.map((guide) => guide.petType).toSet(),
      catalog.petTypes.toSet(),
    );
    expect(catalog.featuredGuideId, 'anjing-jalan');
    for (final guide in catalog.guides) {
      expect(guide.materials, isNotEmpty);
      expect(guide.steps, isNotEmpty);
      expect(guide.note, isNotEmpty);
    }
    expect(() => catalog.guides.clear(), throwsUnsupportedError);
  });

  test(
    'Model membaca JSON, nilai bawaan, dan list yang tidak dapat diubah',
    () {
      final guide = CareGuide.fromJson({
        'id': 'contoh',
        'petType': 'Kucing',
        'category': 'Kebersihan',
        'title': 'Contoh',
        'summary': 'Ringkasan',
        'imagePath': 'assets/images/cat.jpg',
        'materials': ['Sikat'],
        'steps': ['Sikat perlahan'],
        'note': 'Catatan',
      });
      expect(guide.readingMinutes, 4);
      expect(() => guide.steps.add('Ubah'), throwsUnsupportedError);
    },
  );

  test(
    'JSON rusak, ID duplikat, dan referensi unggulan tidak sah ditolak',
    () async {
      expect(() => parseCatalog('{'), throwsFormatException);
      final json = jsonDecode(readGuideFixtureJson()) as Map<String, dynamic>;
      json['featuredGuideId'] = 'tidak-ada';
      expect(() => GuideCatalog.fromJson(json), throwsFormatException);
      json['featuredGuideId'] = 'anjing-jalan';
      (json['guides'] as List).add((json['guides'] as List).first);
      expect(() => GuideCatalog.fromJson(json), throwsFormatException);
    },
  );
}
