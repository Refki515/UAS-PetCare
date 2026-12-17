import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/data/community_repository.dart';
import 'package:petcare/view/community_page.dart';

void main() {
  testWidgets('Feed Kota Malang menyimpan postingan dan tetap mendukung Suka', (
    tester,
  ) async {
    final posts = _TestCommunity();
    addTearDown(posts.close);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 620);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: CommunityPage(
          userId: 'pemilik',
          authorName: 'Pemilik',
          checkLocation: () async => true,
          repository: posts,
        ),
      ),
    );
    await tester.tap(find.text('Cek lokasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('community-create-post')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Merawat bulu kucing');
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Merawat bulu kucing'), findsOneWidget);
    expect(find.text('Komentar'), findsOneWidget);
    expect(find.text('Bagikan'), findsNothing);

    final like = find.byKey(const ValueKey('like-post-demo'));
    await tester.tap(like);
    await tester.pumpAndSettle();
    expect(find.text('Disukai (1)'), findsOneWidget);
    await tester.tap(like);
    await tester.pumpAndSettle();
    expect(find.text('Suka (0)'), findsOneWidget);

    await tester.tap(find.byTooltip('Pilihan postingan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Memilih sikat bulu kucing');
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Memilih sikat bulu kucing'), findsOneWidget);

    await tester.tap(find.byTooltip('Pilihan postingan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada postingan.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Dua akun bisa membaca dan mengomentari postingan yang sama', (
    tester,
  ) async {
    final repository = _TestCommunity();
    addTearDown(repository.close);
    await repository.write(
      userId: 'satu',
      authorName: 'Akun Satu',
      text: 'Merawat kucing',
    );

    Future<void> openComments(String userId, String name) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MaterialApp(
          home: CommunityPage(
            userId: userId,
            authorName: name,
            checkLocation: () async => true,
            repository: repository,
          ),
        ),
      );
      await tester.tap(find.text('Cek lokasi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Komentar'));
      await tester.pumpAndSettle();
    }

    Future<void> saveComment(String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump();
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
    }

    await openComments('dua', 'Akun Dua');
    expect(find.text('Belum ada komentar.'), findsOneWidget);
    await tester.tap(find.text('Tulis komentar'));
    await tester.pumpAndSettle();
    await saveComment('Saya juga punya kucing.');
    expect(find.text('Saya juga punya kucing.'), findsOneWidget);

    await tester.tap(find.byTooltip('Pilihan komentar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await saveComment('Saya punya dua kucing.');

    await openComments('satu', 'Akun Satu');
    expect(find.text('Saya punya dua kucing.'), findsOneWidget);
    expect(find.byTooltip('Pilihan komentar'), findsNothing);
    await tester.tap(find.text('Tulis komentar'));
    await tester.pumpAndSettle();
    await saveComment('Terima kasih sudah berbagi.');

    await openComments('dua', 'Akun Dua');
    expect(find.text('Terima kasih sudah berbagi.'), findsOneWidget);
    await tester.tap(find.byTooltip('Pilihan komentar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Saya punya dua kucing.'), findsNothing);
    expect(find.text('Terima kasih sudah berbagi.'), findsOneWidget);
  });
}

class _TestCommunity implements CommunityRepository {
  final _changes = StreamController<List<CommunityEntry>>.broadcast();
  final _commentChanges = StreamController<List<CommunityEntry>>.broadcast();
  final _comments = <CommunityEntry>[];
  int _nextCommentId = 0;
  CommunityEntry? _entry;

  @override
  Stream<List<CommunityEntry>> watch() async* {
    yield [if (_entry case final entry?) entry];
    yield* _changes.stream;
  }

  @override
  Future<void> write({
    String? entryId,
    required String userId,
    required String authorName,
    required String text,
  }) async {
    _entry = CommunityEntry(
      id: entryId ?? 'demo',
      authorId: userId,
      authorName: authorName,
      text: text,
      likedBy: _entry?.likedBy ?? const [],
    );
    _publish();
  }

  @override
  Future<void> setLike(
    String entryId,
    String userId, {
    required bool liked,
  }) async {
    final entry = _entry!;
    _entry = CommunityEntry(
      id: entryId,
      authorId: entry.authorId,
      authorName: entry.authorName,
      text: entry.text,
      likedBy: [if (liked) userId],
    );
    _publish();
  }

  @override
  Future<void> delete(String entryId) async {
    _entry = null;
    _comments.clear();
    _publish();
  }

  @override
  Stream<List<CommunityEntry>> watchComments(String postId) async* {
    yield List.of(_comments);
    yield* _commentChanges.stream;
  }

  @override
  Future<void> writeComment({
    required String postId,
    String? commentId,
    required String userId,
    required String authorName,
    required String text,
  }) async {
    final comment = CommunityEntry(
      id: commentId ?? '${_nextCommentId++}',
      authorId: userId,
      authorName: authorName,
      text: text,
    );
    if (commentId == null) {
      _comments.insert(0, comment);
    } else {
      _comments[_comments.indexWhere((item) => item.id == commentId)] = comment;
    }
    _commentChanges.add(List.of(_comments));
  }

  @override
  Future<void> deleteComment(String postId, String commentId) async {
    _comments.removeWhere((comment) => comment.id == commentId);
    _commentChanges.add(List.of(_comments));
  }

  void _publish() => _changes.add([if (_entry case final entry?) entry]);

  void close() {
    unawaited(_changes.close());
    unawaited(_commentChanges.close());
  }
}
