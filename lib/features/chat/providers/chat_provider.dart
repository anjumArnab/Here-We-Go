import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/service_providers.dart';
import '../data/chat_service.dart';
import 'chat_state.dart';

final chatProvider = NotifierProvider<ChatNotifier, ChatState>(
  ChatNotifier.new,
);

class ChatNotifier extends Notifier<ChatState> {
  ChatService get _service => ref.read(chatServiceProvider);

  @override
  ChatState build() {
    final service = _service;

    final subscriptions = [
      service.newMessageStream.listen(
        (_) => state = state.copyWith(messages: service.messages),
      ),
      service.allMessagesStream.listen(
        (messages) => state = state.copyWith(messages: messages),
      ),
      service.unreadCountStream.listen(
        (count) => state = state.copyWith(unreadCount: count),
      ),
      service.errorStream.listen(
        (error) => state = state.copyWith(lastError: error),
      ),
    ];
    ref.onDispose(() {
      for (final subscription in subscriptions) {
        subscription.cancel();
      }
    });

    return const ChatState();
  }

  /// Start chatting in the joined room.
  void initialize({required String roomId, required String userId}) {
    _service.initialize(roomId: roomId, userId: userId);
    state = state.copyWith(
      isInitialized: true,
      messages: _service.messages,
      unreadCount: _service.unreadCount,
      currentUserId: _service.currentUserId,
    );
  }

  Future<bool> sendMessage(String message) => _service.sendMessage(message);

  Future<void> requestChatHistory() => _service.requestChatHistory();

  void clearUnreadCount() {
    _service.clearUnreadCount();
    state = state.copyWith(unreadCount: 0);
  }

  void clearMessages() {
    _service.clearMessages();
    state = state.copyWith(messages: const []);
  }

  /// Forget the room, e.g. after disconnecting.
  void reset() {
    _service.reset();
    state = const ChatState();
  }

  void clearLastError() => state = state.copyWith(clearError: true);
}
