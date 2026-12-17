import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/community_repository.dart';
import '../data/malang_location.dart';

class CommunityPage extends StatefulWidget {
  const CommunityPage({
    super.key,
    required this.userId,
    required this.authorName,
    this.checkLocation = checkMalangLocation,
    this.repository,
  });

  final String userId;
  final String authorName;
  final Future<bool> Function() checkLocation;
  final CommunityRepository? repository;

  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {
  Future<bool>? _locationCheck;
  late final _repository = widget.repository ?? CommunityRepository();

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _locationCheck,
    builder: (context, snapshot) {
      if (snapshot.data == true &&
          snapshot.connectionState == ConnectionState.done) {
        return _CommunityFeed(
          repository: _repository,
          userId: widget.userId,
          authorName: widget.authorName,
        );
      }
      final checking = snapshot.connectionState == ConnectionState.waiting;
      final error = snapshot.error;
      final problem = error is MalangLocationException ? error : null;
      final message = switch (snapshot.connectionState) {
        ConnectionState.none =>
          'Aktifkan lokasi untuk bergabung dengan pemilik hewan di Kota Malang.',
        ConnectionState.waiting => 'Memeriksa lokasi perangkat…',
        _ when problem != null => problem.message,
        _ when snapshot.hasError => 'Lokasi belum bisa diperiksa. Coba lagi.',
        _ => 'Komunitas tersedia saat kamu berada di Kota Malang.',
      };

      return Scaffold(
        appBar: AppBar(title: const Text('Komunitas Malang')),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.location_on_outlined,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                  size: 38,
                ),
                const SizedBox(height: 12),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                if (checking)
                  const CircularProgressIndicator()
                else
                  FilledButton(
                    onPressed: () => setState(() {
                      _locationCheck = widget.checkLocation();
                    }),
                    child: Text(
                      _locationCheck == null ? 'Cek lokasi' : 'Cek ulang',
                    ),
                  ),
                if (problem?.openSettings case final openSettings?)
                  TextButton(
                    onPressed: openSettings,
                    child: const Text('Buka pengaturan'),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _CommunityFeed extends StatefulWidget {
  const _CommunityFeed({
    required this.repository,
    required this.userId,
    required this.authorName,
  });

  final CommunityRepository repository;
  final String userId;
  final String authorName;

  @override
  State<_CommunityFeed> createState() => _CommunityFeedState();
}

class _CommunityFeedState extends State<_CommunityFeed> {
  late Stream<List<CommunityEntry>> _entries = widget.repository.watch();
  final _pendingLikes = <String>{};
  bool _deleting = false;

  Future<void> _edit([CommunityEntry? entry]) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _CommunityEditor(
        initialText: entry?.text,
        subject: 'postingan',
        maxLength: CommunityRepository.postLimit,
        onSave: (text) => widget.repository.write(
          entryId: entry?.id,
          userId: widget.userId,
          authorName: widget.authorName,
          text: text,
        ),
      ),
    );
  }

  Future<void> _like(CommunityEntry entry) async {
    if (_pendingLikes.contains(entry.id)) return;
    setState(() => _pendingLikes.add(entry.id));
    try {
      await widget.repository.setLike(
        entry.id,
        widget.userId,
        liked: !entry.likedBy.contains(widget.userId),
      );
    } on FirebaseException {
      if (mounted) _showError('Suka belum bisa disimpan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _pendingLikes.remove(entry.id));
    }
  }

  Future<void> _delete(CommunityEntry entry) async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus postingan?'),
        content: const Text(
          'Kiriman dan komentarnya akan hilang dari Komunitas Malang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await widget.repository.delete(entry.id);
    } on FirebaseException {
      if (mounted) _showError('Postingan belum bisa dihapus. Coba lagi.');
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Komunitas Malang'),
        backgroundColor: colors.primaryContainer,
      ),
      body: SafeArea(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.center,
              colors: [colors.primaryContainer, colors.surface],
            ),
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: StreamBuilder<List<CommunityEntry>>(
                stream: _entries,
                builder: (context, snapshot) {
                  final posts = snapshot.data ?? const <CommunityEntry>[];
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    itemCount: posts.isEmpty ? 2 : posts.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return _surface(
                          context,
                          child: ListTile(
                            key: const Key('community-create-post'),
                            onTap: snapshot.hasData && !snapshot.hasError
                                ? () => _edit()
                                : null,
                            leading: _avatar(colors),
                            title: const Text('Tulis postingan…'),
                            trailing: Icon(
                              Icons.add_circle_outline,
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        );
                      }
                      if (snapshot.hasError) {
                        return Center(
                          child: Column(
                            children: [
                              const Text('Komunitas belum bisa dimuat.'),
                              TextButton(
                                onPressed: () => setState(() {
                                  _entries = widget.repository.watch();
                                }),
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (posts.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            'Belum ada postingan.',
                            textAlign: TextAlign.center,
                          ),
                        );
                      }
                      return _postCard(context, posts[index - 1]);
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _postCard(BuildContext context, CommunityEntry entry) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final liked = entry.likedBy.contains(widget.userId);
    final createdAt = entry.createdAt;
    final date = createdAt == null
        ? 'Baru saja'
        : MaterialLocalizations.of(context).formatShortDate(createdAt);
    return _surface(
      context,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _avatar(colors),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.authorName, style: theme.textTheme.titleSmall),
                      Text(
                        date,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (entry.authorId == widget.userId)
                  PopupMenuButton<String>(
                    tooltip: 'Pilihan postingan',
                    enabled: !_deleting,
                    onSelected: (action) {
                      if (action == 'edit') {
                        _edit(entry);
                      } else {
                        _delete(entry);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Hapus')),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(entry.text, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Divider(height: 1, color: colors.outlineVariant),
            Wrap(
              spacing: 8,
              children: [
                Semantics(
                  selected: liked,
                  child: TextButton.icon(
                    key: ValueKey('like-post-${entry.id}'),
                    onPressed: _pendingLikes.contains(entry.id)
                        ? null
                        : () => _like(entry),
                    icon: Icon(
                      liked ? Icons.favorite : Icons.favorite_border,
                      size: 20,
                    ),
                    label: Text(
                      liked
                          ? 'Disukai (${entry.likedBy.length})'
                          : 'Suka (${entry.likedBy.length})',
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _CommunityCommentsPage(
                        post: entry,
                        repository: widget.repository,
                        userId: widget.userId,
                        authorName: widget.authorName,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline, size: 19),
                  label: const Text('Komentar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatar(ColorScheme colors) => CircleAvatar(
    radius: 17,
    backgroundColor: colors.primaryContainer,
    foregroundColor: colors.onPrimaryContainer,
    child: const Icon(Icons.person_outline, size: 19),
  );

  Widget _surface(BuildContext context, {required Widget child}) => Card(
    color: Colors.white,
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 10),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: child,
  );
}

class _CommunityCommentsPage extends StatefulWidget {
  const _CommunityCommentsPage({
    required this.post,
    required this.repository,
    required this.userId,
    required this.authorName,
  });

  final CommunityEntry post;
  final CommunityRepository repository;
  final String userId;
  final String authorName;

  @override
  State<_CommunityCommentsPage> createState() => _CommunityCommentsPageState();
}

class _CommunityCommentsPageState extends State<_CommunityCommentsPage> {
  late Stream<List<CommunityEntry>> _comments = widget.repository.watchComments(
    widget.post.id,
  );
  bool _deleting = false;

  void _edit([CommunityEntry? comment]) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CommunityEditor(
        initialText: comment?.text,
        subject: 'komentar',
        maxLength: CommunityRepository.commentLimit,
        onSave: (text) => widget.repository.writeComment(
          postId: widget.post.id,
          commentId: comment?.id,
          userId: widget.userId,
          authorName: widget.authorName,
          text: text,
        ),
      ),
    );
  }

  Future<void> _delete(CommunityEntry comment) async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus komentar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _deleting = true);
    try {
      await widget.repository.deleteComment(widget.post.id, comment.id);
    } on FirebaseException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Komentar belum bisa dihapus. Coba lagi.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Komentar')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: StreamBuilder<List<CommunityEntry>>(
              stream: _comments,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Komentar belum bisa dimuat.'),
                      TextButton(
                        onPressed: () => setState(() {
                          _comments = widget.repository.watchComments(
                            widget.post.id,
                          );
                        }),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  );
                }
                final comments = snapshot.data;
                if (comments == null) return const CircularProgressIndicator();
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: comments.isEmpty ? 2 : comments.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.post.authorName,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(widget.post.text),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () => _edit(),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Tulis komentar'),
                          ),
                          Divider(color: colors.outlineVariant),
                        ],
                      );
                    }
                    if (comments.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text('Belum ada komentar.'),
                      );
                    }
                    final comment = comments[index - 1];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(comment.authorName),
                      subtitle: Text(comment.text),
                      trailing: comment.authorId == widget.userId
                          ? PopupMenuButton<String>(
                              tooltip: 'Pilihan komentar',
                              enabled: !_deleting,
                              onSelected: (action) {
                                if (action == 'edit') {
                                  _edit(comment);
                                } else {
                                  _delete(comment);
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Hapus'),
                                ),
                              ],
                            )
                          : null,
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CommunityEditor extends StatefulWidget {
  const _CommunityEditor({
    this.initialText,
    required this.subject,
    required this.maxLength,
    required this.onSave,
  });

  final String? initialText;
  final String subject;
  final int maxLength;
  final Future<void> Function(String) onSave;

  @override
  State<_CommunityEditor> createState() => _CommunityEditorState();
}

class _CommunityEditorState extends State<_CommunityEditor> {
  late final _input = TextEditingController(text: widget.initialText);
  bool _saving = false;
  String? _error;

  Future<void> _submit() async {
    final text = _input.text.trim();
    if (text.isEmpty || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(text);
      if (mounted) Navigator.pop(context);
    } on FirebaseException {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Belum bisa disimpan. Coba lagi.';
      });
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      scrollable: true,
      title: Text(
        widget.initialText == null
            ? 'Tulis ${widget.subject}'
            : 'Edit ${widget.subject}',
      ),
      content: TextField(
        controller: _input,
        enabled: !_saving,
        autofocus: true,
        minLines: 2,
        maxLines: 4,
        maxLength: widget.maxLength,
        onChanged: (_) => setState(() => _error = null),
        decoration: InputDecoration(
          hintText: 'Tulis ${widget.subject}…',
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving || _input.text.trim().isEmpty ? null : _submit,
          child: Text(_saving ? 'Menyimpan…' : 'Simpan'),
        ),
      ],
    ),
  );
}
