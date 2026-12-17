import 'package:flutter/material.dart';

import '../data/petcare_chat_service.dart';

const petCareGreeting =
    'Halo! Mau tanya soal makanan, kebersihan, atau perawatan harian hewanmu?';

class PetCareChatPage extends StatefulWidget {
  const PetCareChatPage({super.key, this.reply});

  final Future<String> Function(List<PetCareMessage>)? reply;

  @override
  State<PetCareChatPage> createState() => _PetCareChatPageState();
}

class _PetCareChatPageState extends State<PetCareChatPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <PetCareMessage>[];
  bool _loading = false;
  String? _failureMessage;

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  void _send() {
    final text = _input.text.trim();
    if (_loading || text.isEmpty) return;
    _input.clear();
    _messages.add((fromUser: true, text: text));
    _requestReply();
  }

  Future<void> _requestReply() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failureMessage = null;
    });
    _scrollToLatest();
    try {
      final reply = widget.reply ?? const PetCareChatService().reply;
      final text = await reply(List.unmodifiable(_messages));
      if (!mounted) return;
      setState(() {
        _messages.add((fromUser: false, text: text));
        _loading = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failureMessage = petCareChatFailureMessage(error);
      });
    }
    _scrollToLatest();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [colors.primaryContainer, colors.surface, colors.surface],
          stops: const [0, .58, 1],
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 15, 20, 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  child: const Icon(Icons.pets_rounded, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Tanya PetCare',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Mulai chat baru',
                  onPressed: _messages.isEmpty || _loading
                      ? null
                      : () {
                          setState(() {
                            _messages.clear();
                            _failureMessage = null;
                          });
                          _input.clear();
                        },
                  icon: const Icon(Icons.restart_alt_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                const _MessageBubble(text: petCareGreeting, fromUser: false),
                for (final message in _messages)
                  _MessageBubble(
                    text: message.text,
                    fromUser: message.fromUser,
                  ),
                if (_loading)
                  const _MessageBubble(
                    text: 'Sedang menjawab…',
                    fromUser: false,
                  ),
                if (_failureMessage case final message?)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 40),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            message,
                            style: TextStyle(color: colors.onSurfaceVariant),
                          ),
                          TextButton(
                            onPressed: _requestReply,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: colors.outlineVariant),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('petcare-chat-input'),
                        controller: _input,
                        maxLength: 400,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(
                          hintText: 'Tanya soal hewanmu…',
                          counterText: '',
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(horizontal: 12),
                        ),
                      ),
                    ),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _input,
                      builder: (context, value, _) => IconButton.filled(
                        tooltip: 'Kirim pesan',
                        style: IconButton.styleFrom(
                          backgroundColor: colors.primary,
                          foregroundColor: colors.onPrimary,
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: _loading || value.text.trim().isEmpty
                            ? null
                            : _send,
                        icon: const Icon(Icons.send_rounded, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.text, required this.fromUser});

  final String text;
  final bool fromUser;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    const rounded = Radius.circular(16);
    return Padding(
      padding: EdgeInsets.only(
        bottom: 14,
        left: fromUser ? 44 : 0,
        right: fromUser ? 0 : 44,
      ),
      child: Row(
        mainAxisAlignment: fromUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!fromUser) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: colors.primaryContainer,
              foregroundColor: colors.onPrimaryContainer,
              child: const Icon(Icons.pets_rounded, size: 16),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: fromUser ? colors.primary : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: rounded,
                  topRight: rounded,
                  bottomLeft: fromUser ? rounded : const Radius.circular(4),
                  bottomRight: fromUser ? const Radius.circular(4) : rounded,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Text(
                  text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: fromUser ? colors.onPrimary : colors.onSurface,
                    height: 1.45,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
