import 'package:cloud_firestore/cloud_firestore.dart';

class CommunityEntry {
  const CommunityEntry({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.text,
    this.createdAt,
    this.likedBy = const [],
  });

  final String id;
  final String authorId;
  final String authorName;
  final String text;
  final DateTime? createdAt;
  final List<String> likedBy;

  factory CommunityEntry.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return CommunityEntry(
      id: doc.id,
      authorId: data['authorId'] as String,
      authorName: data['authorName'] as String,
      text: data['text'] as String,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      likedBy: List<String>.unmodifiable(
        (data['likedBy'] as List?)?.whereType<String>() ?? const <String>[],
      ),
    );
  }
}

class CommunityRepository {
  CommunityRepository({FirebaseFirestore? firestore})
    : _posts = (firestore ?? FirebaseFirestore.instance).collection(
        'malangCommunityPosts',
      );

  static const postLimit = 600;
  static const commentLimit = 300;

  final CollectionReference<Map<String, dynamic>> _posts;

  Stream<List<CommunityEntry>> watch() => _posts
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(CommunityEntry.fromDoc).toList());

  Future<void> write({
    String? entryId,
    required String userId,
    required String authorName,
    required String text,
  }) async {
    if (entryId != null) {
      await _posts.doc(entryId).update({'text': text});
      return;
    }
    await _posts.add({
      'authorId': userId,
      'authorName': authorName,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
      'likedBy': <String>[],
    });
  }

  Future<void> setLike(String entryId, String userId, {required bool liked}) =>
      _posts.doc(entryId).update({
        'likedBy': liked
            ? FieldValue.arrayUnion([userId])
            : FieldValue.arrayRemove([userId]),
      });

  Future<void> delete(String entryId) => _posts.doc(entryId).delete();

  CollectionReference<Map<String, dynamic>> _comments(String postId) =>
      _posts.doc(postId).collection('comments');

  Stream<List<CommunityEntry>> watchComments(String postId) => _comments(postId)
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(CommunityEntry.fromDoc).toList());

  Future<void> writeComment({
    required String postId,
    String? commentId,
    required String userId,
    required String authorName,
    required String text,
  }) async {
    final comments = _comments(postId);
    if (commentId != null) {
      await comments.doc(commentId).update({'text': text});
      return;
    }
    await comments.add({
      'authorId': userId,
      'authorName': authorName,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteComment(String postId, String commentId) =>
      _comments(postId).doc(commentId).delete();
}
