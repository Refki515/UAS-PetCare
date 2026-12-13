import 'package:flutter/foundation.dart';

import '../data/reminder_history_repository.dart';
import '../model/care_schedule.dart';
import '../model/reminder_history.dart';

enum HistoryFilter { all, unread, read }

class NotificationHistoryViewModel extends ChangeNotifier {
  NotificationHistoryViewModel({
    ReminderHistoryRepository? repository,
    DateTime Function()? now,
  }) : _repository = repository ?? MemoryReminderHistoryRepository(),
       _now = now ?? DateTime.now;

  final ReminderHistoryRepository _repository;
  final DateTime Function() _now;
  List<ReminderHistoryEntry> _entries = const [];
  HistoryFilter _filter = HistoryFilter.all;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _loadingInProgress = false;
  bool _disposed = false;
  String? _errorMessage;
  int _sequence = 0;

  List<ReminderHistoryEntry> get entries =>
      List<ReminderHistoryEntry>.unmodifiable(_entries);
  HistoryFilter get filter => _filter;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  int get unreadCount => _entries.where((entry) => !entry.isRead).length;
  List<ReminderHistoryEntry> get filteredEntries => _entries
      .where((entry) {
        return switch (_filter) {
          HistoryFilter.all => true,
          HistoryFilter.unread => !entry.isRead,
          HistoryFilter.read => entry.isRead,
        };
      })
      .toList(growable: false);

  Future<void> load() async {
    if (_disposed || _loadingInProgress || _isSaving) return;
    _loadingInProgress = true;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final loaded = await _repository.load();
      if (_disposed) return;
      _entries = [...loaded]
        ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    } catch (_) {
      if (!_disposed) {
        _errorMessage = 'Riwayat belum bisa dimuat. Silakan coba lagi.';
      }
    } finally {
      _loadingInProgress = false;
      if (!_disposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  void setFilter(HistoryFilter value) {
    if (_disposed || _filter == value) return;
    _filter = value;
    notifyListeners();
  }

  String newEventId() => '${_now().microsecondsSinceEpoch}-${_sequence++}';

  Future<bool> simulateReminder(
    CareSchedule schedule, {
    String? eventId,
    ReminderStatus status = ReminderStatus.unknown,
  }) {
    final entry = ReminderHistoryEntry(
      id: eventId ?? newEventId(),
      schedule: schedule.copyWith(),
      recordedAt: _now(),
      source: ReminderHistorySource.simulation,
      status: status,
    );
    return _write(() => _repository.add(entry));
  }

  Future<bool> recordScheduledReminder(
    CareSchedule schedule,
    String eventId,
    bool scheduled,
  ) {
    final entry = ReminderHistoryEntry(
      id: eventId,
      schedule: schedule.copyWith(),
      recordedAt: _now(),
      source: ReminderHistorySource.scheduled,
      status: scheduled ? ReminderStatus.scheduled : ReminderStatus.failed,
    );
    return _write(() => _repository.add(entry));
  }

  Future<void> confirmDisplayed(Set<String> evidence) async {
    if (evidence.isEmpty) return;
    final confirmed = _entries
        .where(
          (entry) =>
              evidence.contains(entry.id) &&
              (entry.status == ReminderStatus.scheduled ||
                  entry.status == ReminderStatus.submitted),
        )
        .toList();
    if (confirmed.isEmpty) return;
    await _write(() async {
      for (final entry in confirmed) {
        await _repository.setDisplayed(entry.id);
      }
    });
  }

  Future<bool> setRead(String id, bool value) =>
      _write(() => _repository.setRead(id, value));

  Future<bool> markAllRead() => _write(_repository.markAllRead);

  Future<bool> delete(String id) => _write(() => _repository.delete(id));

  Future<bool> clear() => _write(_repository.clear);

  Future<bool> _write(Future<void> Function() operation) async {
    if (_disposed || _isLoading || _isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await operation();
      final loaded = await _repository.load();
      if (_disposed) return false;
      _entries = [...loaded]
        ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
      return true;
    } catch (_) {
      if (!_disposed) {
        _errorMessage = 'Perubahan riwayat belum berhasil. Silakan coba lagi.';
      }
      return false;
    } finally {
      if (!_disposed) {
        _isSaving = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
