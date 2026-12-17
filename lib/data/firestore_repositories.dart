import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../model/care_schedule.dart';
import '../model/reminder_history.dart';
import 'reminder_history_repository.dart';
import 'schedule_repository.dart';

class FirestoreScheduleRepository implements ScheduleRepository {
  FirestoreScheduleRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  late final String? _uid = _auth.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> get _collection {
    final uid = _uid;
    if (uid == null || _auth.currentUser?.uid != uid) {
      throw StateError('Sesi berakhir.');
    }
    return _firestore.collection('users').doc(uid).collection('schedules');
  }

  Map<String, dynamic> _toMap(CareSchedule s) => {
    'id': s.id,
    'petName': s.petName,
    'petType': s.petType,
    'activity': s.activity,
    'scheduledAt': Timestamp.fromDate(s.scheduledAt),
    'note': s.note,
    'isCompleted': s.isCompleted,
    'reminderEnabled': s.reminderEnabled,
  };

  CareSchedule _fromMap(Map<String, dynamic> data) {
    final ts = data['scheduledAt'];
    final date = ts is Timestamp ? ts.toDate() : DateTime.now();
    return CareSchedule(
      id: data['id'] as String? ?? '',
      petName: data['petName'] as String? ?? '',
      petType: data['petType'] as String? ?? 'Kucing',
      activity: data['activity'] as String? ?? '',
      scheduledAt: date,
      note: data['note'] as String? ?? '',
      isCompleted: data['isCompleted'] as bool? ?? false,
      reminderEnabled: data['reminderEnabled'] as bool? ?? false,
    );
  }

  @override
  Future<List<CareSchedule>> load() async {
    final col = _collection;
    final snap = await col.get();
    return snap.docs
        .map((doc) => _fromMap({...doc.data(), 'id': doc.id}))
        .toList();
  }

  @override
  Future<void> save(CareSchedule schedule) async {
    final col = _collection;
    await col.doc(schedule.id).set(_toMap(schedule));
  }

  @override
  Future<void> delete(String id) async {
    final col = _collection;
    await col.doc(id).delete();
  }
}

class FirestoreHistoryRepository implements ReminderHistoryRepository {
  FirestoreHistoryRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  late final String? _uid = _auth.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> get _collection {
    final uid = _uid;
    if (uid == null || _auth.currentUser?.uid != uid) {
      throw StateError('Sesi berakhir.');
    }
    return _firestore.collection('users').doc(uid).collection('history');
  }

  Map<String, dynamic> _toMap(ReminderHistoryEntry e) => {
    'id': e.id,
    'recordedAt': Timestamp.fromDate(e.recordedAt),
    'isRead': e.isRead,
    'source': e.source.name,
    'status': e.status.name,
    'schedule': {
      'id': e.schedule.id,
      'petName': e.schedule.petName,
      'petType': e.schedule.petType,
      'activity': e.schedule.activity,
      'scheduledAt': Timestamp.fromDate(e.schedule.scheduledAt),
      'note': e.schedule.note,
      'isCompleted': e.schedule.isCompleted,
      'reminderEnabled': e.schedule.reminderEnabled,
    },
  };

  ReminderHistoryEntry _fromMap(Map<String, dynamic> data) {
    final schedMap = (data['schedule'] as Map<String, dynamic>?) ?? const {};
    final schedTs = schedMap['scheduledAt'];
    final recTs = data['recordedAt'];
    final sourceName = data['source'] as String? ?? 'simulation';
    final source = ReminderHistorySource.values.firstWhere(
      (s) => s.name == sourceName,
      orElse: () => ReminderHistorySource.simulation,
    );
    return ReminderHistoryEntry(
      id: data['id'] as String? ?? '',
      recordedAt: recTs is Timestamp ? recTs.toDate() : DateTime.now(),
      isRead: data['isRead'] as bool? ?? false,
      source: source,
      status: ReminderStatus.values.firstWhere(
        (value) => value.name == data['status'],
        orElse: () => ReminderStatus.unknown,
      ),
      schedule: CareSchedule(
        id: schedMap['id'] as String? ?? '',
        petName: schedMap['petName'] as String? ?? '',
        petType: schedMap['petType'] as String? ?? 'Kucing',
        activity: schedMap['activity'] as String? ?? '',
        scheduledAt: schedTs is Timestamp ? schedTs.toDate() : DateTime.now(),
        note: schedMap['note'] as String? ?? '',
        isCompleted: schedMap['isCompleted'] as bool? ?? false,
        reminderEnabled: schedMap['reminderEnabled'] as bool? ?? false,
      ),
    );
  }

  @override
  Future<List<ReminderHistoryEntry>> load() async {
    final col = _collection;
    final snap = await col.get();
    return snap.docs.map((doc) => _fromMap(doc.data())).toList();
  }

  @override
  Future<void> add(ReminderHistoryEntry entry) async {
    final col = _collection;
    await col.doc(entry.id).set(_toMap(entry));
  }

  @override
  Future<void> setRead(String id, bool isRead) async {
    final col = _collection;
    await col.doc(id).update({'isRead': isRead});
  }

  @override
  Future<void> setDisplayed(String id) async {
    final col = _collection;
    await col.doc(id).update({'status': ReminderStatus.displayed.name});
  }

  @override
  Future<void> markAllRead() async {
    final col = _collection;
    final snap = await col.where('isRead', isEqualTo: false).get();
    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  @override
  Future<void> delete(String id) async {
    final col = _collection;
    await col.doc(id).delete();
  }

  @override
  Future<void> clear() async {
    final col = _collection;
    final snap = await col.get();
    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
