import '../model/care_schedule.dart';

/// UI prototype boundary. A Firestore implementation can replace this later.
abstract class ScheduleRepository {
  Future<List<CareSchedule>> load();
  Future<void> save(CareSchedule schedule);
  Future<void> delete(String id);
}

/// Keeps changes during this app session only. It never connects to a server.
class MemoryScheduleRepository implements ScheduleRepository {
  MemoryScheduleRepository({List<CareSchedule>? initialSchedules})
    : _items = {
        for (final schedule in initialSchedules ?? _examples())
          schedule.id: schedule,
      };

  final Map<String, CareSchedule> _items;

  static List<CareSchedule> _examples() {
    final now = DateTime.now();
    DateTime nextTime(int hour) {
      final today = DateTime(now.year, now.month, now.day, hour);
      return today.isAfter(now)
          ? today
          : DateTime(now.year, now.month, now.day + 1, hour);
    }

    return [
      CareSchedule(
        id: 'example-milo',
        petName: 'Milo',
        petType: 'Kucing',
        activity: 'Memberi makan',
        scheduledAt: nextTime(7),
        note: 'Siapkan makanan dan air minum yang bersih.',
      ),
      CareSchedule(
        id: 'example-bruno',
        petName: 'Bruno',
        petType: 'Anjing',
        activity: 'Jalan bersama',
        scheduledAt: nextTime(17),
        note: 'Bawa tali dan air minum.',
      ),
    ];
  }

  @override
  Future<List<CareSchedule>> load() async =>
      List<CareSchedule>.unmodifiable(_items.values);

  @override
  Future<void> save(CareSchedule schedule) async {
    _items[schedule.id] = schedule;
  }

  @override
  Future<void> delete(String id) async {
    _items.remove(id);
  }
}
