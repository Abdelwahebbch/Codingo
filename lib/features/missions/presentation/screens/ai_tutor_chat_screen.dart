import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/animations/pressable.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:provider/provider.dart';

/// The tutor for the player's own missions. A question costs one point.
class AITutorChat extends StatefulWidget {
  final Mission mission;
  final ScrollController scrollController;

  const AITutorChat(
      {super.key, required this.mission, required this.scrollController});

  @override
  State<AITutorChat> createState() => _AITutorChatState();
}

class _AITutorChatState extends State<AITutorChat> {
  /// The daily mission whose conversation is stored.
  late final Mission _mission = context
          .read<ProgressProvider>()
          .progress
          .missionById(widget.mission.id) ??
      widget.mission;

  @override
  Widget build(BuildContext context) {
    final points =
        context.select<ProgressProvider, int>((p) => p.progress.totalPoints);
    return TutorChat(
      history: _mission.conversation,
      scrollController: widget.scrollController,
      trailing: Pill(
          label: '$points 💎',
          color: points > 0 ? AppTheme.accentColor : AppTheme.errorColor),
      canAsk: _hasPoints,
      onAsk: (question) =>
          context.read<ProgressProvider>().askTutor(widget.mission, question),
      onAnswered: _save,
    );
  }

  bool _hasPoints() {
    if (context.read<ProgressProvider>().progress.totalPoints > 0) return true;
    showDialog(
        context: context,
        builder: (context) => AlertDialog(
              icon: const Icon(Icons.diamond_outlined,
                  color: AppTheme.accentColor),
              title: const Text("Out of AI points"),
              content: const Text("Keep playing to earn more points ;)"),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text("Got it"))
              ],
            ));
    return false;
  }

  Future<void> _save(String question, String answer) async {
    final dataProvider = context.read<ProgressProvider>();
    try {
      await dataProvider.updateMissionAiPoints(widget.mission.id);
      await dataProvider.addToConversation(_mission, "user", question);
      await dataProvider.addToConversation(_mission, "bot", answer);
    } catch (e) {
      debugPrint('AITutorChat - saving the conversation failed: $e');
    }
  }
}

/// A conversation with the AI tutor.
class TutorChat extends StatefulWidget {
  const TutorChat({
    super.key,
    required this.history,
    required this.scrollController,
    required this.onAsk,
    this.onAnswered,
    this.canAsk,
    this.errorText,
    this.trailing,
  });

  final List<ChatMessage> history;
  final ScrollController scrollController;
  final Future<String> Function(String question) onAsk;
  final void Function(String question, String answer)? onAnswered;

  /// Asked before each question; explains itself when it refuses.
  final bool Function()? canAsk;
  final String Function(Object error)? errorText;
  final Widget? trailing;

  @override
  State<TutorChat> createState() => _TutorChatState();
}

class _TutorChatState extends State<TutorChat> {
  late final List<ChatMessage> _messages = [
    const ChatMessage(role: "bot", message: "What can I help with?"),
    ...widget.history,
  ];
  final TextEditingController _messageController = TextEditingController();
  bool isSending = false;

  @override
  void initState() {
    super.initState();
    _scrollToBottom();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _onSendPressed() {
    if (isSending || _messageController.text.trim().isEmpty) return;
    setState(() => isSending = true);
    _sendMessage();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 8),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.outline,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      gradient: AppTheme.brandGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.auto_awesome_rounded,
                        color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('AI Tutor',
                            style: context.theme.textTheme.titleMedium),
                        Text(isSending ? 'Typing…' : 'Online',
                            style: context.theme.textTheme.bodySmall
                                ?.copyWith(color: AppTheme.successColor)),
                      ],
                    ),
                  ),
                  if (widget.trailing != null) widget.trailing!,
                  IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context)),
                ],
              ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: ListView.builder(
            controller: widget.scrollController,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final msg = _messages[index];
              final isAI = msg.role == "bot";
              return FadeSlideIn(
                key: ValueKey('$index-${msg.message.hashCode}'),
                duration: const Duration(milliseconds: 220),
                offset: Offset(isAI ? -16 : 16, 8),
                child: _Bubble(
                  isAI: isAI,
                  child: msg.message == _thinking
                      ? const _TypingDots()
                      : MarkdownBody(
                          selectable: true,
                          data: msg.message,
                          styleSheet:
                              MarkdownStyleSheet.fromTheme(context.theme)
                                  .copyWith(
                            p: context.theme.textTheme.bodyMedium?.copyWith(
                              color: isAI
                                  ? context.colors.onSurface
                                  : Colors.white,
                            ),
                            code: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 13,
                              backgroundColor: isAI
                                  ? context.colors.surfaceContainerHigh
                                  : Colors.white24,
                              color: isAI
                                  ? context.colors.onSurface
                                  : Colors.white,
                            ),
                            codeblockDecoration: BoxDecoration(
                              color: isAI
                                  ? context.colors.surfaceContainerHigh
                                  : Colors.white24,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                ),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
                16, 8, 16, 12 + MediaQuery.viewInsetsOf(context).bottom),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _onSendPressed(),
                    decoration: InputDecoration(
                      hintText: 'Ask for a hint…',
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 14),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide:
                              BorderSide(color: context.colors.outlineVariant)),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide:
                              BorderSide(color: context.colors.outlineVariant)),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: const BorderSide(
                              color: AppTheme.primaryColor, width: 1.6)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _sendButton(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Rebuilt on its own while typing.
  Widget _sendButton() {
    return ValueListenableBuilder(
      valueListenable: _messageController,
      builder: (context, value, _) {
        final canSend = value.text.trim().isNotEmpty && !isSending;
        return Pressable(
          enabled: canSend,
          onTap: _onSendPressed,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 50,
            width: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: canSend ? AppTheme.brandGradient : null,
              color: canSend ? null : context.colors.surfaceContainerHigh,
            ),
            child: isSending
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : AnimatedRotation(
                    turns: canSend ? 0 : -0.125,
                    duration: const Duration(milliseconds: 180),
                    child: Icon(Icons.send_rounded,
                        color: canSend
                            ? Colors.white
                            : context.colors.onSurfaceVariant),
                  ),
          ),
        );
      },
    );
  }

  static const _thinking = 'Thinking ...';

  void _sendMessage() async {
    if (!(widget.canAsk?.call() ?? true)) {
      setState(() => isSending = false);
      return;
    }
    final question = _messageController.text.trim();
    if (question.isEmpty) {
      setState(() => isSending = false);
      return;
    }
    setState(() {
      _messages.add(ChatMessage(role: "user", message: question));
      _messages.add(const ChatMessage(role: "bot", message: _thinking));
    });
    _messageController.clear();
    _scrollToBottom();
    final String answer;
    try {
      answer = await widget.onAsk(question);
    } catch (e) {
      debugPrint('TutorChat - ask failed: $e');
      if (!mounted) return;
      setState(() {
        _messages.removeLast();
        _messages.add(ChatMessage(
            role: "bot",
            message: widget.errorText?.call(e) ??
                "Sorry, I couldn't answer right now. Please try again."));
        isSending = false;
      });
      _scrollToBottom();
      return;
    }
    if (!mounted) return;
    setState(() {
      _messages.removeLast();
      _messages.add(ChatMessage(role: "bot", message: answer));
      isSending = false;
    });
    _scrollToBottom();
    widget.onAnswered?.call(question, answer);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.scrollController.hasClients) {
        widget.scrollController.animateTo(
          widget.scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.isAI, required this.child});
  final bool isAI;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(18);
    return Align(
      alignment: isAI ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        decoration: BoxDecoration(
          gradient: isAI ? null : AppTheme.brandGradient,
          color: isAI ? context.colors.surface : null,
          border:
              isAI ? Border.all(color: context.colors.outlineVariant) : null,
          borderRadius: BorderRadius.only(
            topLeft: r,
            topRight: r,
            bottomLeft: isAI ? const Radius.circular(4) : r,
            bottomRight: isAI ? r : const Radius.circular(4),
          ),
        ),
        child: child,
      ),
    );
  }
}

/// Three dots bouncing in turn while the tutor is thinking.
class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1000))
    ..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      width: 44,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < 3; i++)
              Transform.translate(
                offset: Offset(
                    0,
                    -4 *
                        math.max(
                            0,
                            math.sin(
                                (_controller.value - i * 0.18) * 2 * math.pi))),
                child: CircleAvatar(
                  radius: 4,
                  backgroundColor: context.colors.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
