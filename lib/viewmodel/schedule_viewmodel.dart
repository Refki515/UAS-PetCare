import 'package:flutter/foundation.dart';

import '../data/schedule_repository.dart';
import '../model/care_schedule.dart';

enum ScheduleFilter { pending, completed, all }

class ScheduleViewModel extends ChangeNotifier {
  ScheduleViewModel({
    ScheduleRepository? repository,
    required this.isKnownPetType,
    DateTime Function()? now,
    this.scheduleReminder,
    this.cancelReminder,
  }) : _repository = repository ?? MemoryScheduleRepository(),
       _now = now ?? DateTime.now;

  final ScheduleRepository _repository;
  final bool Function(String) isKnownPetType;
  final DateTime Function() _now;
  final Future<bool> Function(CareSchedule schedule)? scheduleReminder;
  final Future<void> Function(String id)? cancelReminder;
  String? reminderMessage;
  List<CareSchedule> _schedules = const [];
  bool _isLoading = true;
  bool _isSaving = false;
  bool _disposed = false;
  int _sequence = 0;
  String? _errorMessage;
  ScheduleFilter _filter = ScheduleFilter.pending;

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  ScheduleFilter get filter => _filter;
  List<CareSchedule> get schedules =>
      List<CareSchedule>.unmodifiable(_schedules);
  int get pendingCount => _schedules.where((s) => !s.isCompleted).length;
  int get completedCount => _schedules.where((s) => s.isCompleted).length;

  List<CareSchedule> get filteredSchedules => _schedules
      .where((s) {
        return switch (_filter) {
          ScheduleFilter.pending => !s.isCompleted,
          ScheduleFilter.completed => s.isCompleted,
          ScheduleFilter.all => true,
        };
      })
      .toList(growable: false);

  CareSchedule? get nextSchedule {
    for (final schedule in _schedules) {
      if (!schedule.isCompleted && schedule.scheduledAt.isAfter(_now())) {
        return schedule;
      }
    }
    return null;
  }

  Future<void> load() async {
    if (_disposed || _isSaving) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final loaded = await _repository.load();
      if (_disposed) return;
      _schedules = [...loaded]
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    } catch (_) {
      if (!_disposed) _errorMessage = 'Jadwal belum bisa dimuat. Coba lagi.';
    } finally {
      if (!_disposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  void setFilter(ScheduleFilter value) {
    if (_disposed || _filter == value) return;
    _filter = value;
    notifyListeners();
  }

  Future<bool> save(CareSchedule draft) async {
    if (_disposed || _isLoading || _isSaving) return false;
    if (draft.petName.trim().isEmpty ||
        draft.activity.trim().isEmpty ||
        (!isKnownPetType(draft.petType) &&
            !_schedules.any(
              (s) => s.id == draft.id && s.petType == draft.petType,
            ))) {
      _errorMessage = 'Lengkapi nama hewan, jenis hewan, dan kegiatan.';
      notifyListeners();
      return false;
    }
    if (!draft.isCompleted && !draft.scheduledAt.isAfter(_now())) {
      _errorMessage = 'Pilih tanggal dan jam yang belum lewat.';
      notifyListeners();
      return false;
    }
    final schedule = draft.copyWith(
      id: draft.id.isEmpty
          ? 'schedule-${_now().microsecondsSinceEpoch}-${_sequence++}'
          : draft.id,
      petName: draft.petName.trim(),
      activity: draft.activity.trim(),
      note: draft.note.trim(),
    );
    reminderMessage = null;
    return _write(() async {
      await _repository.save(schedule);
      if (schedule.reminderEnabled && !schedule.isCompleted) {
        await cancelReminder?.call(schedule.id);
        await _setReminder(schedule);
      } else {
        await cancelReminder?.call(schedule.id);
      }
    });
  }

  Future<void> _setReminder(CareSchedule schedule) async {
    final callback = scheduleReminder;
    if (callback == null) return;
    final scheduled = await callback(schedule);
    reminderMessage = scheduled
        ? 'Pengingat berhasil dijadwalkan.'
        : 'Jadwal tersimpan, tetapi pengingat gagal dijadwalkan.';
  }

  Future<bool> toggleCompleted(CareSchedule schedule) async {
    final updated = schedule.copyWith(isCompleted: !schedule.isCompleted);
    reminderMessage = null;
    return _write(() async {
      await _repository.save(updated);
      if (updated.isCompleted) {
        await cancelReminder?.call(updated.id);
      } else if (updated.reminderEnabled) {
        await _setReminder(updated);
      }
    });
  }

  Future<bool> delete(CareSchedule schedule) => deleteSelected([schedule]);

  Future<bool> deleteSelected(List<CareSchedule> schedules) {
    if (schedules.isEmpty) return Future.value(false);
    if (_disposed || _isLoading || _isSaving) return Future.value(false);
    reminderMessage = null;
    return _write(() async {
      var failed = false;
      var reminderFailed = false;
      for (final schedule in schedules) {
        try {
          await _repository.delete(schedule.id);
        } catch (_) {
          failed = true;
          continue;
        }
        _schedules = _schedules
            .where((item) => item.id != schedule.id)
            .toList();
        try {
          await cancelReminder?.call(schedule.id);
        } catch (_) {
          reminderFailed = true;
        }
      }
      if (reminderFailed) {
        reminderMessage = 'Sebagian pengingat belum bisa dibatalkan.';
      }
      if (failed) throw StateError('Sebagian jadwal belum terhapus.');
    });
  }

  Future<bool> _write(Future<void> Function() operation) async {
    if (_disposed || _isLoading || _isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await operation();
      final loaded = await _repository.load();
      if (_disposed) return false;
      _schedules = [...loaded]
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
      return true;
    } catch (_) {
      if (!_disposed) {
        _errorMessage = 'Perubahan jadwal belum berhasil. Silakan coba lagi.';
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
