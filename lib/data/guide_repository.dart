import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../model/care_guide.dart';

class GuideCatalog {
  GuideCatalog.fromJson(Map<String, dynamic> json)
    : petGroups = json['petGroups'] != null
          ? Map<String, List<String>>.unmodifiable(
              (json['petGroups'] as Map<String, dynamic>).map(
                (k, v) => MapEntry(
                  k,
                  List<String>.unmodifiable((v as List).cast<String>()),
                ),
              ),
            )
          : const {
              'Mamalia': ['Kucing', 'Anjing', 'Kelinci', 'Hamster', 'Marmut'],
              'Unggas & Burung': ['Burung Kicau', 'Ayam Hias', 'Bebek'],
              'Akuatik & Ikan': [
                'Ikan Cupang',
                'Ikan Mas Koki',
                'Ikan Guppy',
                'Kura-kura Air',
              ],
              'Reptil & Eksotis': ['Gecko', 'Sugar Glider', 'Landak Mini'],
            },
      petTypes = List<String>.unmodifiable(json['petTypes'] as List),
      categories = List<String>.unmodifiable(json['categories'] as List),
      featuredGuideId = json['featuredGuideId'] as String,
      popularGuideIds = List<String>.unmodifiable(
        json['popularGuideIds'] as List,
      ),
      guides = List<CareGuide>.unmodifiable(
        (json['guides'] as List).map(
          (item) => CareGuide.fromJson(item as Map<String, dynamic>),
        ),
      ) {
    final ids = guides.map((guide) => guide.id).toSet();
    if (guides.isEmpty ||
        ids.length != guides.length ||
        !ids.contains(featuredGuideId) ||
        !popularGuideIds.every(ids.contains) ||
        !categories.contains('Semua') ||
        guides.any(
          (guide) =>
              !petTypes.contains(guide.petType) ||
              !categories.contains(guide.category),
        )) {
      throw const FormatException('Isi katalog panduan tidak valid.');
    }
  }

  final Map<String, List<String>> petGroups;
  final List<String> petTypes;
  final List<String> categories;
  final String featuredGuideId;
  final List<String> popularGuideIds;
  final List<CareGuide> guides;
}

class GuideRepository {
  const GuideRepository({this.apiUrl = defaultApiUrl, this.client});

  static const String defaultApiUrl =
      'https://raw.githubusercontent.com/Refki515/petcareUTSMobile/main/assets/data/guides.json';

  final String apiUrl;
  final http.Client? client;

  Future<GuideCatalog> load() async {
    // 1. Coba ambil data dari REST API Cloud via internet
    final httpClient = client ?? http.Client();
    try {
      final response = await httpClient
          .get(Uri.parse(apiUrl))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        debugPrint('PetCare: Berhasil memuat panduan dari REST API ($apiUrl)');
        final apiCatalog = parseCatalog(response.body);
        if (apiCatalog.petTypes.length >= 15) {
          return apiCatalog;
        }
        debugPrint(
          'PetCare: REST API berisi data lama (${apiCatalog.petTypes.length} hewan), beralih ke aset lokal yang memiliki ${15} hewan.',
        );
      } else {
        debugPrint(
          'PetCare: REST API mengembalikan status ${response.statusCode}, beralih ke aset lokal.',
        );
      }
    } catch (e) {
      debugPrint(
        'PetCare: Gagal terhubung ke REST API ($e), beralih ke aset lokal.',
      );
    } finally {
      if (client == null) httpClient.close();
    }

    // 2. Fallback otomatis ke data lokal jika offline / jaringan bermasalah
    final jsonText = await rootBundle.loadString('assets/data/guides.json');
    return parseCatalog(jsonText);
  }
}

GuideCatalog parseCatalog(String jsonText) {
  final json = jsonDecode(jsonText) as Map<String, dynamic>;
  return GuideCatalog.fromJson(json);
}
