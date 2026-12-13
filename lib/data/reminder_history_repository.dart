import '../model/care_schedule.dart';
import '../model/reminder_history.dart';

abstract class ReminderHistoryRepository {
  Future<List<ReminderHistoryEntry>> load();
  Future<void> add(ReminderHistoryEntry entry);
  Future<void> setRead(String id, bool isRead);
  Future<void> setDisplayed(String id);
  Future<void> markAllRead();
  Future<void> delete(String id);
  Future<void> clear();
}

/// Preview data only; this repository does not deliver Android notifications.
class MemoryReminderHistoryRepository implements ReminderHistoryRepository {
  MemoryReminderHistoryRepository({List<ReminderHistoryEntry>? initialEntries})
    : _entries = {
        for (final entry in initialEntries ?? _examples()) entry.id: entry,
      };

  final Map<String, ReminderHistoryEntry> _entries;

  static List<ReminderHistoryEntry> _examples() {
    final now = DateTime.now();
    ReminderHistoryEntry example({
      required String id,
      required String pet,
      required String type,
      required String activity,
      required DateTime time,
      bool isRead = false,
      String note = '',
    }) => ReminderHistoryEntry(
      id: id,
      schedule: CareSchedule(
        id: id == 'history-milo'
            ? 'example-milo'
            : id == 'history-bruno'
            ? 'example-bruno'
            : 'example-luna',
        petName: pet,
        petType: type,
        activity: activity,
        scheduledAt: time,
        note: note,
        reminderEnabled: true,
      ),
      recordedAt: time,
      isRead: isRead,
      source: ReminderHistorySource.example,
    );
    return [
      example(
        id: 'history-milo',
        pet: 'Milo',
        type: 'Kucing',
        activity: 'Memberi makan',
        time: now.subtract(const Duration(minutes: 12)),
        note: 'Siapkan makanan dan air minum yang bersih.',
      ),
      example(
        id: 'history-bruno',
        pet: 'Bruno',
        type: 'Anjing',
        activity: 'Jalan bersama',
        time: now.subtract(const Duration(minutes: 45)),
        note: 'Bawa tali dan air minum.',
      ),
      example(
        id: 'history-luna',
        pet: 'Luna',
        type: 'Kelinci',
        activity: 'Membersihkan kandang',
        time: DateTime(now.year, now.month, now.day - 1, 16),
        isRead: true,
        note: 'Ganti alas kandang dan bersihkan tempat minum.',
      ),
    ];
  }

  @override
  Future<List<ReminderHistoryEntry>> load() async =>
      List<ReminderHistoryEntry>.unmodifiable(_entries.values);

  @override
  Future<void> add(ReminderHistoryEntry entry) async {
    _entries[entry.id] = entry;
  }

  @override
  Future<void> setRead(String id, bool isRead) async {
    final entry = _entries[id];
    if (entry != null) _entries[id] = entry.copyWith(isRead: isRead);
  }

  @override
  Future<void> setDisplayed(String id) async {
    final entry = _entries[id];
    if (entry != null) {
      _entries[id] = entry.copyWith(status: ReminderStatus.displayed);
    }
  }

  @override
  Future<void> markAllRead() async {
    _entries.updateAll((_, entry) => entry.copyWith(isRead: true));
  }

  @override
  Future<void> delete(String id) async {
    _entries.remove(id);
  }

  @override
  Future<void> clear() async {
    _entries.clear();
  }
}
