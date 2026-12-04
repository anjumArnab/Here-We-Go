import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:herewego/core/network/socket_client.dart';
import 'package:herewego/core/providers/service_providers.dart';
import 'package:herewego/features/connection/data/connection_service.dart';
import 'package:herewego/features/connection/data/connection_status.dart';
import 'package:herewego/features/connection/providers/connection_provider.dart';

class FakeConnectionService extends ConnectionService {
  FakeConnectionService() : super(SocketClient());

  final status = StreamController<ConnectionStatus>.broadcast();
  final users = StreamController<List<String>>.broadcast();
  final errors = StreamController<String>.broadcast();

  bool connectResult = true;
  bool connectCalled = false;

  @override
  Stream<ConnectionStatus> get connectionStream => status.stream;
  @override
  Stream<List<String>> get roomUsersStream => users.stream;
  @override
  Stream<String> get errorStream => errors.stream;

  @override
  Future<bool> connectToServer({
    required String serverUrl,
    required String roomId,
    required String userId,
  }) async {
    connectCalled = true;
    return connectResult;
  }

  @override
  Future<void> dispose() async {}
}

Future<void> pump() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeConnectionService service;
  late ProviderContainer container;

  setUp(() {
    service = FakeConnectionService();
    container = ProviderContainer(
      overrides: [connectionServiceProvider.overrideWithValue(service)],
    );
  });
  tearDown(() => container.dispose());

  test('starts disconnected', () {
    final state = container.read(connectionProvider);
    expect(state.isConnected, isFalse);
    expect(state.isConnecting, isFalse);
    expect(state.roomUsers, isEmpty);
  });

  test('mirrors server status into state', () async {
    container.read(connectionProvider);

    service.status.add(
      ConnectionStatus(
        isConnected: true,
        roomId: 'room',
        userId: 'me',
        message: 'hello',
        roomUsers: const ['me', 'you'],
      ),
    );
    await pump();

    final state = container.read(connectionProvider);
    expect(state.isConnected, isTrue);
    expect(state.roomId, 'room');
    expect(state.userId, 'me');
    expect(state.statusMessage, 'hello');
    expect(state.roomUsers, ['me', 'you']);
  });

  test('a status without ids clears them', () async {
    container.read(connectionProvider);

    service.status.add(
      ConnectionStatus(isConnected: true, roomId: 'room', userId: 'me'),
    );
    await pump();
    service.status.add(ConnectionStatus(isConnected: false, message: 'Left'));
    await pump();

    final state = container.read(connectionProvider);
    expect(state.isConnected, isFalse);
    expect(state.roomId, isNull);
    expect(state.userId, isNull);
  });

  test('room users and errors update independently', () async {
    container.read(connectionProvider);

    service.users.add(['a', 'b', 'c']);
    service.errors.add('boom');
    await pump();

    final state = container.read(connectionProvider);
    expect(state.roomUsers, ['a', 'b', 'c']);
    expect(state.lastError, 'boom');

    container.read(connectionProvider.notifier).clearLastError();
    expect(container.read(connectionProvider).lastError, isNull);
  });

  test('connectToServer toggles isConnecting and returns the result', () async {
    final notifier = container.read(connectionProvider.notifier);
    service.errors.add('old error');
    await pump();

    final states = <bool>[];
    container.listen(
      connectionProvider,
      (_, next) => states.add(next.isConnecting),
    );

    final success = await notifier.connectToServer(
      serverUrl: 'http://x',
      roomId: 'r',
      userId: 'u',
    );

    expect(success, isTrue);
    expect(service.connectCalled, isTrue);
    expect(states, [true, false]);
    expect(container.read(connectionProvider).lastError, isNull);
  });

  test('stops listening once disposed', () async {
    container.read(connectionProvider);
    expect(service.status.hasListener, isTrue);

    container.dispose();

    expect(service.status.hasListener, isFalse);
    expect(service.users.hasListener, isFalse);
    expect(service.errors.hasListener, isFalse);
  });
}
