import 'dart:convert';

import 'package:http/http.dart' as http;

import '../model/care_guide.dart';

class GuideCatalog {
  GuideCatalog.fromJson(Map<String, dynamic> json)
    : petGroups = Map<String, List<String>>.unmodifiable(
        (json['petGroups'] as Map<String, dynamic>).map(
          (name, types) =>
              MapEntry(name, List<String>.unmodifiable(types as List)),
        ),
      ),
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
    final groupedPets = petGroups.values.expand((types) => types).toList();
    if (guides.isEmpty ||
        petTypes.isEmpty ||
        petTypes.toSet().length != petTypes.length ||
        groupedPets.length != petTypes.length ||
        groupedPets.toSet().length != petTypes.length ||
        !groupedPets.every(petTypes.contains) ||
        ids.length != guides.length ||
        !ids.contains(featuredGuideId) ||
        !popularGuideIds.every(ids.contains) ||
        !categories.contains('Semua') ||
        guides.any(
          (guide) =>
              !(petGroups[guide.petGroup]?.contains(guide.petType) ?? false) ||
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
      'https://api.github.com/repos/Refki515/Modul-14-UAS-PetCare/contents/assets/data/guides.json?ref=main';

  final String apiUrl;
  final http.Client? client;

  Future<GuideCatalog> load() async {
    final uri = Uri.parse(apiUrl);
    final httpClient = client ?? http.Client();
    try {
      final response = await httpClient
          .get(
            uri,
            headers: const {'Accept': 'application/vnd.github.raw+json'},
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw http.ClientException(
          'Gagal mengambil katalog (HTTP ${response.statusCode}).',
          uri,
        );
      }
      return parseCatalog(utf8.decode(response.bodyBytes));
    } finally {
      if (client == null) httpClient.close();
    }
  }
}

GuideCatalog parseCatalog(String jsonText) {
  final json = jsonDecode(jsonText) as Map<String, dynamic>;
  return GuideCatalog.fromJson(json);
}
