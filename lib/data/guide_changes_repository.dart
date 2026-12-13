import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/care_guide.dart';

class GuideChangesRepository {
  GuideChangesRepository(String uid, {FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance,
      _uid = uid;

  final FirebaseFirestore _db;
  final String _uid;

  CollectionReference<Map<String, dynamic>> get _favorites =>
      _db.collection('users').doc(_uid).collection('favorites');

  CollectionReference<Map<String, dynamic>> get _changes =>
      _db.collection('guideChanges');

  Future<Set<String>> loadFavorites() async =>
      (await _favorites.get()).docs.map((doc) => doc.id).toSet();

  Future<void> setFavorite(String id, bool saved) => saved
      ? _favorites.doc(id).set({'savedAt': FieldValue.serverTimestamp()})
      : _favorites.doc(id).delete();

  Future<Map<String, CareGuide?>> loadChanges() async {
    final snapshot = await _changes.get();
    return {
      for (final doc in snapshot.docs)
        doc.id: doc.data()['deleted'] == true
            ? null
            : CareGuide.fromJson({...doc.data(), 'id': doc.id}),
    };
  }

  Future<void> save(CareGuide guide) => _changes.doc(guide.id).set({
    'petType': guide.petType,
    'petGroup': guide.petGroup,
    'category': guide.category,
    'title': guide.title,
    'summary': guide.summary,
    'imagePath': guide.imagePath,
    'materials': guide.materials,
    'steps': guide.steps,
    'note': guide.note,
    'readingMinutes': guide.readingMinutes,
  });

  Future<void> delete(String id) => _changes.doc(id).set({'deleted': true});
}
