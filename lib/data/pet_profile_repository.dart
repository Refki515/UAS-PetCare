import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/pet_profile.dart';

abstract class PetProfileRepository {
  Future<List<PetProfile>> load();
  Future<PetProfile> save(PetProfile profile);
  Future<void> delete(String id);
}

class FirestorePetProfileRepository implements PetProfileRepository {
  FirestorePetProfileRepository(String uid)
    : _profiles = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('pets');

  final CollectionReference<Map<String, dynamic>> _profiles;

  @override
  Future<List<PetProfile>> load() async {
    final snapshot = await _profiles.get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      return PetProfile(
        id: doc.id,
        name: data['name'] as String,
        type: data['type'] as String,
        note: data['note'] as String? ?? '',
      );
    }).toList();
  }

  @override
  Future<PetProfile> save(PetProfile profile) async {
    final doc = profile.id.isEmpty
        ? _profiles.doc()
        : _profiles.doc(profile.id);
    await doc.set({
      'name': profile.name,
      'type': profile.type,
      if (profile.note.isNotEmpty) 'note': profile.note,
    });
    return PetProfile(
      id: doc.id,
      name: profile.name,
      type: profile.type,
      note: profile.note,
    );
  }

  @override
  Future<void> delete(String id) => _profiles.doc(id).delete();
}
