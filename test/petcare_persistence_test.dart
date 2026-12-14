import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/data/guide_changes_repository.dart';
import 'package:petcare/data/reminder_history_repository.dart';
import 'package:petcare/data/schedule_repository.dart';
import 'package:petcare/model/care_guide.dart';
import 'package:petcare/model/care_schedule.dart';
import 'package:petcare/model/reminder_history.dart';
import 'package:petcare/viewmodel/guide_viewmodel.dart';
import 'package:petcare/viewmodel/notification_history_viewmodel.dart';
import 'package:petcare/viewmodel/schedule_viewmodel.dart';

import 'catalog_fixture.dart';

void main() {
  test('Favorit per akun dan edit/hapus panduan dimuat kembali', () async {
    final shared = <String, CareGuide?>{};
    final firstAccount = _GuideStore(shared);
    final secondAccount = _GuideStore(shared);
    GuideViewModel open(_GuideStore store) {
      final vm = GuideViewModel(
        repository: const FileGuideRepository(),
        changesRepository: store,
      );
      addTearDown(vm.dispose);
      return vm;
    }

    final vm = open(firstAccount);
    await vm.loadGuides();
    expect(await vm.toggleBookmark('kucing-bulu'), isTrue);
    final original = vm.guideById('kucing-bulu')!;
    final revised = CareGuide(
      id: original.id,
      petType: original.petType,
      category: original.category,
      title: 'Judul revisi',
      summary: original.summary,
      imagePath: original.imagePath,
      materials: original.materials,
      steps: original.steps,
      note: original.note,
    );
    expect(await vm.saveGuide(revised), isTrue);
    expect(await vm.deleteGuide('kucing-minum'), isTrue);
    expect(await vm.deleteGuide('anjing-jalan'), isFalse);

    final reopened = open(firstAccount);
    await reopened.loadGuides();
    expect(reopened.bookmarkedGuides.single.title, 'Judul revisi');
    expect(reopened.guideById('kucing-minum'), isNull);
    final another = open(secondAccount);
    await another.loadGuides();
    expect(another.bookmarkedGuides, isEmpty);
    expect(another.guideById('kucing-bulu')?.title, 'Judul revisi');
  });

  test(
    'Jadwal dimuat kembali dan daftar kosong setelah hapus terakhir',
    () async {
      final repository = MemoryScheduleRepository(initialSchedules: []);
      final now = DateTime(2035, 1, 1);
      ScheduleViewModel open() {
        final vm = ScheduleViewModel(
          repository: repository,
          now: () => now,
          isKnownPetType: readGuideFixture().petTypes.contains,
        );
        addTearDown(vm.dispose);
        return vm;
      }

      final vm = open();
      await vm.load();
      expect(await vm.save(_schedule(now)), isTrue);
      final reopened = open();
      await reopened.load();
      expect(reopened.schedules.single.petName, 'Luna');
      expect(await reopened.delete(reopened.schedules.single), isTrue);
      final empty = open();
      await empty.load();
      expect(empty.schedules, isEmpty);
    },
  );

  test('Hanya pengingat dengan bukti tampil yang ditandai tampil', () async {
    final now = DateTime(2035, 1, 1);
    final vm = NotificationHistoryViewModel(
      repository: MemoryReminderHistoryRepository(initialEntries: []),
      now: () => now,
    );
    addTearDown(vm.dispose);
    await vm.load();
    await vm.recordScheduledReminder(_schedule(now), 'ok', true);
    await vm.recordScheduledReminder(_schedule(now), 'failed', false);
    await vm.recordScheduledReminder(_schedule(now), 'pending', true);
    await vm.confirmDisplayed({'ok', 'failed'});
    expect(
      {for (final entry in vm.entries) entry.id: entry.status},
      {
        'ok': ReminderStatus.displayed,
        'failed': ReminderStatus.failed,
        'pending': ReminderStatus.scheduled,
      },
    );
  });
}

CareSchedule _schedule(DateTime now) => CareSchedule(
  id: '',
  petName: 'Luna',
  petType: 'Kucing',
  activity: 'Sikat bulu',
  scheduledAt: now.add(const Duration(hours: 1)),
  reminderEnabled: true,
);

class _GuideStore implements GuideChangesRepository {
  _GuideStore(this.changes);
  final Map<String, CareGuide?> changes;
  final Set<String> _favorites = {};

  @override
  Future<Map<String, CareGuide?>> loadChanges() async => Map.of(changes);
  @override
  Future<Set<String>> loadFavorites() async => Set.of(_favorites);
  @override
  Future<void> setFavorite(String id, bool saved) async {
    if (saved) {
      _favorites.add(id);
    } else {
      _favorites.remove(id);
    }
  }

  @override
  Future<void> save(CareGuide guide) async => changes[guide.id] = guide;
  @override
  Future<void> delete(String id) async => changes[id] = null;
}
