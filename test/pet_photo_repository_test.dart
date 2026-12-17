import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:petcare/data/pet_photo_repository.dart';

void main() {
  test('Semua jenis hewan katalog memiliki kategori foto Wikimedia', () {
    final catalog =
        jsonDecode(File('assets/data/guides.json').readAsStringSync())
            as Map<String, dynamic>;
    expect(
      PetPhotoRepository.categories.keys,
      unorderedEquals((catalog['petTypes'] as List).cast<String>()),
    );
  });

  test('Wikimedia Commons memuat maksimal enam foto berlisensi', () async {
    const source = 'https://commons.wikimedia.org/wiki/File:Cat.jpg';
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.host, 'commons.wikimedia.org');
      expect(request.url.path, '/w/api.php');
      expect(
        request.url.queryParameters['gcmtitle'],
        'Category:Quality images of cats',
      );
      final photos = List.generate(8, (index) {
        return {
          'title': 'File:Cat $index.jpg',
          'imageinfo': [
            {
              'mime': index == 0 ? 'image/svg+xml' : 'image/jpeg',
              'thumburl': 'https://thumb.wikimedia.org/test/cat-$index.jpg',
              'descriptionurl': source,
              'extmetadata': {
                'LicenseShortName': {'value': 'CC BY 2.5'},
                'Artist': {'value': '<a>Ana &amp; Sari</a>'},
              },
            },
          ],
        };
      });
      return http.Response(
        jsonEncode({
          'query': {'pages': photos},
        }),
        200,
      );
    });
    addTearDown(client.close);

    final photos = await PetPhotoRepository(client: client).load('Kucing');
    expect(photos, hasLength(6));
    expect(photos.first.title, 'Cat 1');
    expect(photos.first.artist, 'Ana & Sari');
    expect(photos.first.license, 'CC BY 2.5');
    expect(photos.first.source.toString(), source);
  });

  test(
    'Respons error Wikimedia diteruskan agar galeri bisa dicoba ulang',
    () async {
      final client = MockClient((request) async {
        expect(request.url.queryParameters['gcmtitle'], 'Category:Pet rabbits');
        return http.Response('{"error":{"code":"ratelimited"}}', 200);
      });
      addTearDown(client.close);
      await expectLater(
        PetPhotoRepository(client: client).load('Kelinci'),
        throwsFormatException,
      );
    },
  );
}
