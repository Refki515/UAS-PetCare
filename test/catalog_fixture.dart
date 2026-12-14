import 'dart:io';

import 'package:petcare/data/guide_repository.dart';

class FileGuideRepository extends GuideRepository {
  const FileGuideRepository();

  @override
  Future<GuideCatalog> load() async => readGuideFixture();
}

GuideCatalog readGuideFixture() => parseCatalog(readGuideFixtureJson());

String readGuideFixtureJson() =>
    File('assets/data/guides.json').readAsStringSync();
