import 'dart:convert';

import 'package:http/http.dart' as http;

class PetPhoto {
  const PetPhoto({
    required this.title,
    required this.thumbnail,
    required this.source,
    required this.artist,
    required this.license,
  });

  final String title;
  final Uri thumbnail;
  final Uri source;
  final String artist;
  final String license;
}

class PetPhotoRepository {
  const PetPhotoRepository({this.client});

  static final endpoint = Uri.https('commons.wikimedia.org', '/w/api.php');
  static const categories = {
    'Kucing': 'Quality images of cats',
    'Anjing': 'Quality images of dogs',
    'Kelinci': 'Pet rabbits',
    'Hamster': 'Mesocricetus auratus',
    'Marmut': 'Cavia porcellus',
    'Burung Kicau': 'Domestic canary breeds',
    'Ayam Hias': 'Silkie',
    'Bebek': 'Domestic ducks',
    'Ikan Cupang': 'Betta splendens',
    'Ikan Mas Koki': 'Carassius auratus',
    'Ikan Guppy': 'Poecilia reticulata',
    'Kura-kura Air': 'Trachemys scripta elegans',
    'Gecko': 'Eublepharis macularius',
    'Sugar Glider': 'Petaurus breviceps',
    'Landak Mini': 'Atelerix albiventris',
  };
  static const userAgent =
      'PetCare/1.0 (https://github.com/Refki515/Modul-14-UAS-PetCare)';
  final http.Client? client;
  static final _requests = <String, Future<List<PetPhoto>>>{};
  static Future<void> _requestQueue = Future<void>.value();

  Future<List<PetPhoto>> load(String pet) {
    if (client != null) return _fetch(pet);
    return _requests.putIfAbsent(pet, () {
      final request = _requestQueue.then((_) => _fetch(pet));
      _requestQueue = request.then<void>(
        (photos) {
          if (photos.isEmpty) _requests.remove(pet);
        },
        onError: (Object error, StackTrace stack) {
          _requests.remove(pet);
        },
      );
      return request;
    });
  }

  Future<List<PetPhoto>> _fetch(String pet) async {
    final category = categories[pet];
    if (category == null) throw ArgumentError.value(pet, 'pet');
    final httpClient = client ?? http.Client();
    try {
      final response = await httpClient
          .get(
            endpoint.replace(
              queryParameters: {
                'action': 'query',
                'format': 'json',
                'formatversion': '2',
                'origin': '*',
                'generator': 'categorymembers',
                'gcmtitle': 'Category:$category',
                'gcmtype': 'file',
                'gcmlimit': '15',
                'prop': 'imageinfo',
                'iiprop': 'url|mime|extmetadata',
                'iiurlwidth': '640',
                'iiextmetadatafilter':
                    'Artist|Credit|LicenseShortName|Restrictions',
                'iiextmetadatalanguage': 'en',
              },
            ),
            headers: const {'Api-User-Agent': userAgent},
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw http.ClientException(
          'Wikimedia Commons HTTP ${response.statusCode}',
        );
      }

      final result = jsonDecode(utf8.decode(response.bodyBytes));
      if (result is! Map<String, dynamic> || result.containsKey('error')) {
        throw const FormatException('Respons Wikimedia Commons tidak valid.');
      }
      final pages = result['query']?['pages'];
      if (pages is! List) return const [];
      return pages
          .whereType<Map<String, dynamic>>()
          .map(_parsePhoto)
          .whereType<PetPhoto>()
          .take(6)
          .toList(growable: false);
    } finally {
      if (client == null) httpClient.close();
    }
  }

  PetPhoto? _parsePhoto(Map<String, dynamic> page) {
    final images = page['imageinfo'];
    if (images is! List || images.isEmpty || images.first is! Map) return null;
    final image = images.first as Map;
    if (!const {
      'image/jpeg',
      'image/png',
      'image/webp',
    }.contains(image['mime'])) {
      return null;
    }
    final title = page['title'];
    final thumbnail = Uri.tryParse(image['thumburl']?.toString() ?? '');
    final source = Uri.tryParse(image['descriptionurl']?.toString() ?? '');
    if (title is! String ||
        thumbnail == null ||
        thumbnail.scheme != 'https' ||
        !const {
          'upload.wikimedia.org',
          'thumb.wikimedia.org',
        }.contains(thumbnail.host) ||
        source == null ||
        source.scheme != 'https' ||
        source.host != endpoint.host) {
      return null;
    }
    final metadata = image['extmetadata'];
    if (metadata is! Map) return null;
    final license = _metadataText(metadata['LicenseShortName']);
    if (!RegExp(
          r'^(CC BY(-SA)? ([1-4]\.0|2\.5)|CC0( 1\.0)?|Public domain)$',
        ).hasMatch(license) ||
        _metadataText(metadata['Restrictions']).isNotEmpty) {
      return null;
    }
    final artist = _metadataText(metadata['Artist']);
    final credit = _metadataText(metadata['Credit']);
    if (artist.isEmpty && credit.isEmpty && license.startsWith('CC BY')) {
      return null;
    }
    return PetPhoto(
      title: title
          .replaceFirst('File:', '')
          .replaceFirst(RegExp(r'\.[^.]+$'), ''),
      thumbnail: thumbnail,
      source: source,
      artist: artist.isNotEmpty ? artist : credit,
      license: license,
    );
  }

  String _metadataText(Object? entry) {
    if (entry is! Map || entry['value'] is! String) return '';
    return (entry['value'] as String)
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&')
        .trim();
  }
}
