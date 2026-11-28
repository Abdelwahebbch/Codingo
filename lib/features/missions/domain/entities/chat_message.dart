/// One message in the AI tutor conversation.
class ChatMessage {
  const ChatMessage({required this.role, required this.message});

  /// `user` or `bot`.
  final String role;
  final String message;
}
