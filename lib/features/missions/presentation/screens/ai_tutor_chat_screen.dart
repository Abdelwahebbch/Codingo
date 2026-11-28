import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:provider/provider.dart';

class AITutorChat extends StatefulWidget {
  final Mission mission;
  final ScrollController scrollController;

  const AITutorChat(
      {super.key, required this.mission, required this.scrollController});

  @override
  State<AITutorChat> createState() => _AITutorChatState();
}

class _AITutorChatState extends State<AITutorChat> {
  final List<ChatMessage> _messages = [
    const ChatMessage(role: "bot", message: "What can I help with?")
  ];
  final TextEditingController _messageController = TextEditingController();

  /// The daily mission whose conversation is stored.
  late final Mission _mission;
  bool isSending = false;

  @override
  void initState() {
    super.initState();
    final progress =
        Provider.of<ProgressProvider>(context, listen: false).progress;
    _mission = progress.missionById(widget.mission.id) ?? widget.mission;
    _messages.addAll(_mission.conversation);
    _scrollToBottom();
    _messageController.addListener(() {
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: AppTheme.cardColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Row(
            children: [
              const Icon(Icons.psychology, color: AppTheme.accentColor),
              const SizedBox(width: 12),
              const Text("AI Tutor",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const Spacer(),
              IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context)),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: widget.scrollController,
            padding: const EdgeInsets.all(16),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final msg = _messages[index];
              final isAI = msg.role == "bot";
              return Align(
                alignment: isAI ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.7),
                  decoration: BoxDecoration(
                    color: isAI ? AppTheme.cardColor : AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(15).copyWith(
                      bottomLeft:
                          isAI ? Radius.zero : const Radius.circular(15),
                      bottomRight:
                          isAI ? const Radius.circular(15) : Radius.zero,
                    ),
                  ),
                  child: MarkdownBody(selectable: true, data: msg.message),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  decoration: InputDecoration(
                    hintText: "Ask for a hint...",
                    filled: true,
                    fillColor: AppTheme.cardColor,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FloatingActionButton.small(
                onPressed: () {
                  if (!isSending && _messageController.text.isNotEmpty) {
                    setState(() {
                      isSending = true;
                    });
                    _sendMessage();
                  } else {
                    null;
                  }
                },
                backgroundColor: _messageController.text.isNotEmpty
                    ? AppTheme.primaryColor
                    : Colors.grey,
                child: !isSending
                    ? (const Icon(Icons.send, color: Colors.white))
                    : const Padding(
                        padding: EdgeInsets.all(10.0),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _sendMessage() async {
    final dataProvider = Provider.of<ProgressProvider>(context, listen: false);
    if (dataProvider.progress.totalPoints <= 0) {
      isSending = false;
      showDialog(
          context: context,
          builder: (context) => AlertDialog(
                title: const Text(
                  "Out of Ai Points",
                ),
                content: const Text("Keep playing to earn more points ;)"),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text("Got it"))
                ],
              ));
      return;
    }
    if (_messageController.text.isEmpty) return;
    final question = _messageController.text;
    setState(() {
      _messages.add(ChatMessage(role: "user", message: question));
      _messages.add(const ChatMessage(role: "bot", message: "Thinking ..."));
    });
    _messageController.clear();
    _scrollToBottom();
    final answer = await dataProvider.askTutor(widget.mission, question);
    if (!mounted) return;
    setState(() {
      _messages.removeLast();
      _messages.add(ChatMessage(role: "bot", message: answer));
      isSending = false;
    });
    await dataProvider.updateMissionAiPoints(widget.mission.id);
    await dataProvider.addToConversation(_mission, "user", question);
    await dataProvider.addToConversation(_mission, "bot", answer);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.scrollController.hasClients) {
        widget.scrollController.animateTo(
          widget.scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }
}
