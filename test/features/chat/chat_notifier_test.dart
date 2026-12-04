import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:herewego/core/network/socket_client.dart';
import 'package:herewego/core/providers/service_providers.dart';
import 'package:herewego/core/services/notification_service.dart';
import 'package:herewego/features/chat/data/chat_message.dart';
import 'package:herewego/features/chat/data/chat_service.dart';
import 'package:herewego/features/chat/providers/chat_provider.dart';

class FakeChatService extends ChatService {
  FakeChatService() : super(SocketClient(), NotificationService());

  final newMessages = StreamController<ChatMessage>.broadcast();
  final allMessages = StreamController<List<ChatMessage>>.broadcast();
  final unread = StreamController<int>.broadcast();
  final errors = StreamController<String>.broadcast();

  final List<ChatMessage> stored = [];
  int unreadValue = 0;
  String? userId;

  @override
  void initialize({required String roomId, required String userId}) {
    this.userId = userId;
  }

  @override
  void reset() {
    userId = null;
  }

  @override
  String? get currentUserId => userId;

  @override
  Stream<ChatMessage> get newMessageStream => newMessages.stream;
  @override
  Stream<List<ChatMessage>> get allMessagesStream => allMessages.stream;
  @override
  Stream<int> get unreadCountStream => unread.stream;
  @override
  Stream<String> get errorStream => errors.stream;

  @override
  List<ChatMessage> get messages => List.unmodifiable(stored);
  @override
  int get unreadCount => unreadValue;

  @override
  Future<void> dispose() async {}
}

ChatMessage message(String id, String user) => ChatMessage(
  messageId: id,
  userId: user,
  message: 'text $id',
  timestamp: DateTime(2026).toIso8601String(),
);

Future<void> pump() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeChatService service;
  late ProviderContainer container;

  setUp(() {
    service = FakeChatService();
    container = ProviderContainer(
      overrides: [chatServiceProvider.overrideWithValue(service)],
    );
  });
  tearDown(() => container.dispose());

  test('a new message refreshes the list from the service', () async {
    container.read(chatProvider);

    service.stored.add(message('1', 'a'));
    service.newMessages.add(service.stored.first);
    await pump();

    expect(container.read(chatProvider).messages, hasLength(1));
  });

  test('full history replaces the list', () async {
    container.read(chatProvider);

    service.allMessages.add([message('1', 'a'), message('2', 'b')]);
    await pump();

    expect(container.read(chatProvider).messages, hasLength(2));
  });

  test('unread count and errors are tracked', () async {
    container.read(chatProvider);

    service.unread.add(3);
    service.errors.add('send failed');
    await pump();

    final state = container.read(chatProvider);
    expect(state.unreadCount, 3);
    expect(state.lastError, 'send failed');

    container.read(chatProvider.notifier).clearLastError();
    expect(container.read(chatProvider).lastError, isNull);
  });

  test('initialize marks the chat ready for the user', () {
    final notifier = container.read(chatProvider.notifier);

    notifier.initialize(roomId: 'room', userId: 'me');

    final state = container.read(chatProvider);
    expect(state.isInitialized, isTrue);
    expect(state.currentUserId, 'me');
  });

  test('reset returns to the empty state', () async {
    container.read(chatProvider);
    service.unread.add(2);
    service.allMessages.add([message('1', 'a')]);
    await pump();

    container.read(chatProvider.notifier).reset();

    final state = container.read(chatProvider);
    expect(state.messages, isEmpty);
    expect(state.unreadCount, 0);
    expect(state.isInitialized, isFalse);
    expect(state.currentUserId, isNull);
  });
}
