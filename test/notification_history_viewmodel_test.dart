import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/data/reminder_history_repository.dart';
import 'package:petcare/model/care_schedule.dart';
import 'package:petcare/model/reminder_history.dart';
import 'package:petcare/viewmodel/notification_history_viewmodel.dart';

void main() {
  final now = DateTime(2030, 1, 1, 10);
  final schedule = CareSchedule(
    id: 's-1',
    petName: 'Milo',
    petType: 'Kucing',
    activity: 'Memberi makan',
    scheduledAt: DateTime(2030, 1, 1, 12),
    note: 'Catatan asli',
  );
  ReminderHistoryEntry entry(String id, int minute, {bool read = false}) =>
      ReminderHistoryEntry(
        id: id,
        schedule: schedule,
        recordedAt: now.subtract(Duration(minutes: minute)),
        isRead: read,
      );

  Future<NotificationHistoryViewModel> create(
    ReminderHistoryRepository repo,
  ) async {
    final vm = NotificationHistoryViewModel(repository: repo, now: () => now);
    addTearDown(vm.dispose);
    await vm.load();
    return vm;
  }

  test(
    'Riwayat diurutkan dari terbaru, dihitung, dan disaring berdasarkan status',
    () async {
      final vm = await create(
        MemoryReminderHistoryRepository(
          initialEntries: [entry('old', 60, read: true), entry('new', 5)],
        ),
      );
      expect(vm.entries.map((e) => e.id), ['new', 'old']);
      expect(vm.unreadCount, 1);
      vm.setFilter(HistoryFilter.read);
      expect(vm.filteredEntries.single.id, 'old');
      vm.setFilter(HistoryFilter.unread);
      expect(vm.filteredEntries.single.id, 'new');
      expect(() => vm.entries.clear(), throwsUnsupportedError);
    },
  );

  test(
    'Status dibaca dapat diubah dan tandai semua memperbarui filter serta badge',
    () async {
      final vm = await create(
        MemoryReminderHistoryRepository(
          initialEntries: [entry('one', 1), entry('two', 2)],
        ),
      );
      expect(await vm.setRead('one', true), isTrue);
      expect(vm.unreadCount, 1);
      expect(await vm.setRead('one', false), isTrue);
      expect(vm.unreadCount, 2);
      expect(await vm.markAllRead(), isTrue);
      vm.setFilter(HistoryFilter.unread);
      expect(vm.filteredEntries, isEmpty);
      expect(vm.unreadCount, 0);
      vm.setFilter(HistoryFilter.read);
      expect(vm.filteredEntries.length, 2);
    },
  );

  test(
    'Simulasi menyimpan snapshot jadwal dan ID unik tanpa mengubah jadwal',
    () async {
      final vm = await create(
        MemoryReminderHistoryRepository(initialEntries: []),
      );
      expect(await vm.simulateReminder(schedule), isTrue);
      expect(
        await vm.simulateReminder(schedule.copyWith(petName: 'Nama baru')),
        isTrue,
      );
      expect(vm.entries.map((e) => e.id).toSet().length, 2);
      final snapshot = vm.entries.singleWhere(
        (e) => e.schedule.petName == 'Milo',
      );
      expect(snapshot.schedule.note, 'Catatan asli');
      expect(snapshot.schedule.scheduledAt, schedule.scheduledAt);
      expect(snapshot.source, ReminderHistorySource.simulation);
      expect(vm.unreadCount, 2);
      expect(schedule.petName, 'Milo');
    },
  );

  test(
    'Hapus satu dan hapus semua riwayat tidak mengubah snapshot jadwal asal',
    () async {
      final vm = await create(
        MemoryReminderHistoryRepository(
          initialEntries: [entry('one', 1), entry('two', 2)],
        ),
      );
      expect(await vm.delete('one'), isTrue);
      expect(vm.entries.single.id, 'two');
      expect(await vm.clear(), isTrue);
      expect(vm.entries, isEmpty);
      expect(vm.unreadCount, 0);
      expect(schedule.note, 'Catatan asli');
    },
  );

  test(
    'Kegagalan simpan tidak membuat entri palsu dan dapat dicoba lagi',
    () async {
      final repo = FailingHistoryRepository();
      final vm = await create(repo);
      expect(await vm.simulateReminder(schedule), isFalse);
      expect(vm.entries, isEmpty);
      expect(vm.isSaving, isFalse);
      expect(vm.errorMessage, isNotNull);
      repo.fail = false;
      expect(await vm.simulateReminder(schedule), isTrue);
      expect(vm.errorMessage, isNull);
      expect(vm.entries.length, 1);
    },
  );

  test('Tanggal riwayat mengenali kemarin saat pergantian tahun', () {
    expect(reminderHistoryDate(DateTime(2029, 12, 31), now: now), 'Kemarin');
    expect(reminderHistoryDate(now, now: now), 'Hari ini');
  });
}

class FailingHistoryRepository extends MemoryReminderHistoryRepository {
  FailingHistoryRepository() : super(initialEntries: []);
  bool fail = true;
  @override
  Future<void> add(ReminderHistoryEntry entry) async {
    if (fail) throw StateError('Simulasi gagal menyimpan');
    await super.add(entry);
  }
}
