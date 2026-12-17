import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/data/pet_profile_repository.dart';
import 'package:petcare/data/schedule_repository.dart';
import 'package:petcare/main.dart';
import 'package:petcare/model/pet_profile.dart';
import 'package:petcare/view/home_page.dart';
import 'package:petcare/view/pet_profiles_page.dart';
import 'package:petcare/view/schedule_page.dart';
import 'package:petcare/viewmodel/pet_profile_viewmodel.dart';
import 'package:petcare/viewmodel/schedule_viewmodel.dart';

import 'catalog_fixture.dart';

void main() {
  final catalog = readGuideFixture();
<<<<<<< Updated upstream
  testWidgets('Tab Profil Hewan membuka koleksi dan detail yang sama', (
    tester,
  ) async {
    final repository = _TestPetRepository();
    await repository.save(
      const PetProfile(id: 'milo', name: 'Milo', type: 'Kucing'),
    );
    await tester.pumpWidget(
      PetCareApp(
        home: PetCareShell(
          guideRepository: const FileGuideRepository(),
          petProfileRepository: repository,
=======
  testWidgets(
    'Profil membuka Profil Hewan dan tombol kembali memulihkan tab Profil',
    (tester) async {
      final repository = _TestPetRepository();
      await repository.save(
        const PetProfile(id: 'milo', name: 'Milo', type: 'Kucing'),
      );
      await tester.pumpWidget(
        PetCareApp(
          home: PetCareShell(
            guideRepository: const FileGuideRepository(),
            petProfileRepository: repository,
          ),
>>>>>>> Stashed changes
        ),
      );
      await tester.tap(find.text('Profil').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-pet-profiles')));
      await tester.pumpAndSettle();
      expect(find.text('Milo'), findsOneWidget);
      await tester.tap(find.text('Milo'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('schedule-from-pet-profile')),
        findsOneWidget,
      );
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Milo'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
            .currentIndex,
        4,
      );
      expect(find.byKey(const Key('open-pet-profiles')), findsOneWidget);
    },
  );

  testWidgets(
    'Profil hewan mengisi jadwal dan perubahan profil menjaga jadwal',
    (tester) async {
      final repository = _TestPetRepository();
      final profiles = PetProfileViewModel(
        repository,
        isKnownPetType: catalog.petTypes.contains,
      );
      final schedules = ScheduleViewModel(
        isKnownPetType: catalog.petTypes.contains,
        repository: MemoryScheduleRepository(initialSchedules: []),
      );
      addTearDown(profiles.dispose);
      addTearDown(schedules.dispose);
      await profiles.load();
      await schedules.load();

      await tester.pumpWidget(
        MaterialApp(
          home: PetProfilesPage(
            viewModel: profiles,
            petGroups: catalog.petGroups,
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('add-pet-profile')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan profil'));
      await tester.pumpAndSettle();
      expect(find.text('Isi nama hewan terlebih dahulu.'), findsOneWidget);

      const nameField = Key('pet-profile-name');
      const noteField = Key('pet-profile-note');
      const note = 'Makanan favorit: pakan basah.';
      await tester.enterText(find.byKey(nameField), '  Bintik  ');
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Anjing').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan profil'));
      await tester.pumpAndSettle();
      expect(repository.profiles.values.single.name, 'Bintik');
      expect(repository.profiles.values.single.type, 'Anjing');

      await tester.tap(find.text('Bintik'));
      await tester.pumpAndSettle();
      expect(find.text('Detail hewan'), findsOneWidget);
      expect(find.text('Mamalia'), findsOneWidget);
      expect(find.text('Catatan Hewan'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();

      final reopened = PetProfileViewModel(
        repository,
        isKnownPetType: catalog.petTypes.contains,
      );
      addTearDown(reopened.dispose);
      await reopened.load();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SchedulePage(
              viewModel: schedules,
              petProfiles: reopened,
              petGroups: catalog.petGroups,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add-schedule')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('choose-saved-pet')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bintik · Anjing'));
      await tester.pumpAndSettle();
      expect(find.text('Bintik'), findsOneWidget);
      expect(find.text('Anjing (Mamalia)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('save-schedule')));
      await tester.pumpAndSettle();
      expect(schedules.schedules.single.petName, 'Bintik');
      expect(schedules.schedules.single.petType, 'Anjing');

      await tester.pumpWidget(
        MaterialApp(
          home: PetProfilesPage(
            viewModel: reopened,
            petGroups: catalog.petGroups,
            scheduleViewModel: schedules,
          ),
        ),
      );
      await tester.pumpAndSettle();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 600);
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bintik'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Kelola Bintik'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit profil hewan'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(nameField), 'Bintik Baru');
      await tester.enterText(find.byKey(noteField), '  $note  ');
      await tester.tap(find.text('Simpan profil'));
      await tester.pumpAndSettle();
      expect(repository.profiles.values.single.name, 'Bintik Baru');
      expect(repository.profiles.values.single.note, note);
      expect(find.text('Bintik Baru'), findsOneWidget);
      final noteText = find.text(note);
      await tester.scrollUntilVisible(noteText, 100);
      expect(noteText, findsOneWidget);
      await reopened.load();
      await tester.pumpAndSettle();
      expect(reopened.profiles.single.note, note);
      expect(noteText, findsOneWidget);

      await tester.tap(find.byTooltip('Kelola Bintik Baru'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit profil hewan'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextFormField>(find.byKey(noteField)).controller!.text,
        note,
      );
      await tester.enterText(find.byKey(noteField), '');
      await tester.tap(find.text('Simpan profil'));
      await tester.pumpAndSettle();
      expect(repository.profiles.values.single.note, isEmpty);
      expect(find.text('Catatan Hewan'), findsNothing);

      final schedule = find.byKey(const Key('schedule-from-pet-profile'));
      await tester.ensureVisible(schedule);
      await tester.pumpAndSettle();
      await tester.tap(schedule);
      await tester.pumpAndSettle();
      expect(find.text('Tambah jadwal'), findsOneWidget);
      expect(find.text('Bintik Baru'), findsOneWidget);
      expect(find.text('Anjing (Mamalia)'), findsOneWidget);
      final save = find.byKey(const Key('save-schedule'));
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(
        schedules.schedules.map((item) => item.petName),
        unorderedEquals(['Bintik', 'Bintik Baru']),
      );

      await tester.tap(find.byTooltip('Kelola Bintik Baru'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus profil hewan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(repository.profiles, isEmpty);
      expect(find.text('Belum ada profil hewan.'), findsOneWidget);
      expect(schedules.schedules, hasLength(2));
      expect(tester.takeException(), isNull);
    },
  );
}

class _TestPetRepository implements PetProfileRepository {
  final profiles = <String, PetProfile>{};

  @override
  Future<List<PetProfile>> load() async => profiles.values.toList();

  @override
  Future<PetProfile> save(PetProfile profile) async {
    final id = profile.id.isEmpty ? 'bintik' : profile.id;
    return profiles[id] = PetProfile(
      id: id,
      name: profile.name,
      type: profile.type,
      note: profile.note,
    );
  }

  @override
  Future<void> delete(String id) async {
    profiles.remove(id);
  }
}
