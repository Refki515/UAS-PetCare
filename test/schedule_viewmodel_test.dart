import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/data/schedule_repository.dart';
import 'package:petcare/model/care_schedule.dart';
import 'package:petcare/viewmodel/schedule_viewmodel.dart';

import 'catalog_fixture.dart';

void main() {
  final types = readGuideFixture().petTypes;
  final now = DateTime(2030, 1, 1, 8);
  CareSchedule item({String id = '', String name = 'Milo', int hour = 10}) =>
      CareSchedule(
        id: id,
        petName: name,
        petType: 'Kucing',
        activity: 'Memberi makan',
        scheduledAt: DateTime(2030, 1, 1, hour),
      );

  Future<ScheduleViewModel> create([ScheduleRepository? repository]) async {
    final vm = ScheduleViewModel(
      isKnownPetType: types.contains,
      repository: repository ?? MemoryScheduleRepository(initialSchedules: []),
      now: () => now,
    );
    addTearDown(vm.dispose);
    await vm.load();
    return vm;
  }

  test(
    'Jadwal diurutkan dan filter status menghasilkan data yang sesuai',
    () async {
      final vm = await create(
        MemoryScheduleRepository(
          initialSchedules: [
            item(id: 'late', hour: 16),
            item(id: 'early').copyWith(isCompleted: true),
          ],
        ),
      );
      expect(vm.schedules.map((s) => s.id), ['early', 'late']);
      expect(vm.pendingCount, 1);
      expect(vm.completedCount, 1);
      expect(vm.filteredSchedules.single.id, 'late');
      vm.setFilter(ScheduleFilter.completed);
      expect(vm.filteredSchedules.single.id, 'early');
      vm.setFilter(ScheduleFilter.all);
      expect(vm.filteredSchedules.length, 2);
      expect(() => vm.schedules.clear(), throwsUnsupportedError);
    },
  );

  test(
    'Jadwal baru dirapikan, mendapat ID berbeda, dan dapat dimuat ulang',
    () async {
      final repo = MemoryScheduleRepository(initialSchedules: []);
      final vm = await create(repo);
      expect(await vm.save(item(name: '  Luna  ')), isTrue);
      expect(await vm.save(item(name: 'Bruno')), isTrue);
      expect(vm.schedules.first.petName, 'Luna');
      expect(vm.schedules.map((s) => s.id).toSet().length, 2);
      expect((await repo.load()).length, 2);
    },
  );

  test('Nama kosong, jenis hewan tidak sah, dan waktu lewat ditolak', () async {
    final vm = await create();
    expect(await vm.save(item(name: '   ')), isFalse);
    expect(await vm.save(item(hour: 7)), isFalse);
    expect(await vm.save(item().copyWith(petType: 'Tidak ada')), isFalse);
    expect(vm.schedules, isEmpty);
    expect(vm.errorMessage, isNotNull);
  });

  test('Edit mengganti jadwal yang sama dan tidak membuat duplikat', () async {
    final vm = await create();
    await vm.save(item());
    final first = vm.schedules.single;
    expect(
      await vm.save(
        first.copyWith(
          petName: 'Milo baru',
          reminderEnabled: true,
          note: '  Bawa air  ',
        ),
      ),
      isTrue,
    );
    expect(vm.schedules.single.id, first.id);
    expect(vm.schedules.single.petName, 'Milo baru');
    expect(vm.schedules.single.note, 'Bawa air');
    expect(vm.schedules.single.reminderEnabled, isTrue);
  });

  test(
    'Selesai dapat dibatalkan dan penghapusan memperbarui jumlah jadwal',
    () async {
      final vm = await create();
      await vm.save(item());
      expect(await vm.toggleCompleted(vm.schedules.single), isTrue);
      expect(vm.filteredSchedules, isEmpty);
      expect(vm.completedCount, 1);
      expect(await vm.toggleCompleted(vm.schedules.single), isTrue);
      expect(vm.pendingCount, 1);
      expect(await vm.delete(vm.schedules.single), isTrue);
      expect(vm.schedules, isEmpty);
      expect(vm.nextSchedule, isNull);
    },
  );

  test(
    'Kegagalan penyimpanan tidak menghilangkan data dan dapat dicoba ulang',
    () async {
      final repo = FailingRepository();
      final vm = await create(repo);
      expect(await vm.save(item()), isFalse);
      expect(vm.schedules, isEmpty);
      expect(vm.isSaving, isFalse);
      expect(vm.errorMessage, isNotNull);
      repo.fail = false;
      expect(await vm.save(item()), isTrue);
      expect(vm.errorMessage, isNull);
      expect(vm.schedules.length, 1);
    },
  );

  test('Label tanggal mengenali pergantian bulan dan tahun', () {
    expect(
      scheduleDate(DateTime(2031, 1, 1), now: DateTime(2030, 12, 31)),
      'Besok',
    );
    expect(scheduleDate(DateTime(2030, 1, 1), now: now), 'Hari ini');
    expect(scheduleDate(DateTime(2031, 2, 3), now: now), '3 Februari 2031');
    expect(scheduleTime(DateTime(2030, 1, 1, 7, 5)), '07:05');
  });
}

class FailingRepository extends MemoryScheduleRepository {
  FailingRepository() : super(initialSchedules: []);
  bool fail = true;
  @override
  Future<void> save(CareSchedule schedule) async {
    if (fail) throw StateError('Simulasi penyimpanan gagal');
    await super.save(schedule);
  }
}
