import 'package:flutter/foundation.dart';

import '../data/pet_profile_repository.dart';
import '../model/pet_profile.dart';

class PetProfileViewModel extends ChangeNotifier {
  PetProfileViewModel(this._repository, {required this.isKnownPetType});

  final PetProfileRepository _repository;
  final bool Function(String) isKnownPetType;
  List<PetProfile> _profiles = const [];
  bool _busy = false;
  bool _disposed = false;
  String? _errorMessage;

  List<PetProfile> get profiles => _profiles;
  bool get busy => _busy;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    await _run('Profil hewan belum bisa dimuat.', _repository.load);
  }

  Future<bool> save(PetProfile profile) {
    if (_busy || _disposed) return Future.value(false);
    final name = profile.name.trim();
    final note = profile.note.trim();
    if (name.isEmpty ||
        name.runes.length > 40 ||
        (!isKnownPetType(profile.type) &&
            !_profiles.any(
              (pet) => pet.id == profile.id && pet.type == profile.type,
            ))) {
      _errorMessage = 'Isi nama dan pilih jenis hewan yang sesuai.';
      notifyListeners();
      return Future.value(false);
    }
    if (note.runes.length > PetProfile.maxNoteLength) {
      _errorMessage = 'Catatan maksimal ${PetProfile.maxNoteLength} karakter.';
      notifyListeners();
      return Future.value(false);
    }
    return _run('Profil hewan belum bisa disimpan.', () async {
      final saved = await _repository.save(
        PetProfile(id: profile.id, name: name, type: profile.type, note: note),
      );
      return [..._profiles.where((pet) => pet.id != saved.id), saved];
    });
  }

  Future<bool> delete(String id) =>
      _run('Profil hewan belum bisa dihapus.', () async {
        await _repository.delete(id);
        return _profiles.where((pet) => pet.id != id).toList();
      });

  Future<bool> _run(
    String error,
    Future<List<PetProfile>> Function() operation,
  ) async {
    if (_busy || _disposed) return false;
    _busy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final pets = await operation();
      if (_disposed) return false;
      _profiles = List.unmodifiable(
        [
          ...pets,
        ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
      );
      return true;
    } catch (_) {
      if (!_disposed) _errorMessage = error;
      return false;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
