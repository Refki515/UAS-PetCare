import 'care_schedule.dart';

enum ReminderHistorySource { example, simulation, scheduled }

enum ReminderStatus { unknown, scheduled, failed, submitted, displayed }

/// A snapshot, so changing or deleting a schedule never rewrites old history.
class ReminderHistoryEntry {
  const ReminderHistoryEntry({
    required this.id,
    required this.schedule,
    required this.recordedAt,
    this.isRead = false,
    this.source = ReminderHistorySource.simulation,
    this.status = ReminderStatus.unknown,
  });

  final String id;
  final CareSchedule schedule;
  final DateTime recordedAt;
  final bool isRead;
  final ReminderHistorySource source;
  final ReminderStatus status;

  String get statusLabel => switch (status) {
    ReminderStatus.unknown => 'Belum terverifikasi',
    ReminderStatus.scheduled => 'Berhasil dijadwalkan',
    ReminderStatus.failed => 'Gagal',
    ReminderStatus.submitted => 'Diajukan ke perangkat',
    ReminderStatus.displayed => 'Tampil di perangkat',
  };

  String get message =>
      'Waktunya ${schedule.activity.toLowerCase()} untuk ${schedule.petName}.';

  String get sourceLabel => switch (source) {
    ReminderHistorySource.example => 'Contoh',
    ReminderHistorySource.simulation => 'Manual',
    ReminderHistorySource.scheduled => 'Jadwal',
  };

  ReminderHistoryEntry copyWith({bool? isRead, ReminderStatus? status}) =>
      ReminderHistoryEntry(
        id: id,
        schedule: schedule,
        recordedAt: recordedAt,
        isRead: isRead ?? this.isRead,
        source: source,
        status: status ?? this.status,
      );
}

String reminderHistoryDate(DateTime date, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final day = DateTime(date.year, date.month, date.day);
  final yesterday = DateTime(
    reference.year,
    reference.month,
    reference.day - 1,
  );
  return day == yesterday ? 'Kemarin' : scheduleDate(date, now: reference);
}
