import '../data/chat_message.dart';

class ChatState {
  const ChatState({
    this.messages = const [],
    this.unreadCount = 0,
    this.lastError,
    this.isInitialized = false,
    this.currentUserId,
  });

  final List<ChatMessage> messages;
  final int unreadCount;
  final String? lastError;
  final bool isInitialized;
  final String? currentUserId;

  ChatState copyWith({
    List<ChatMessage>? messages,
    int? unreadCount,
    String? lastError,
    bool? isInitialized,
    String? currentUserId,
    bool clearError = false,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      unreadCount: unreadCount ?? this.unreadCount,
      lastError: clearError ? null : (lastError ?? this.lastError),
      isInitialized: isInitialized ?? this.isInitialized,
      currentUserId: currentUserId ?? this.currentUserId,
    );
  }
}
