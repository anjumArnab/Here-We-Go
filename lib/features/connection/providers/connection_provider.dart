import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/service_providers.dart';
import '../data/connection_service.dart';
import 'connection_state.dart';

final connectionProvider =
    NotifierProvider<ConnectionNotifier, ConnectionSessionState>(
      ConnectionNotifier.new,
    );

class ConnectionNotifier extends Notifier<ConnectionSessionState> {
  ConnectionService get _service => ref.read(connectionServiceProvider);

  @override
  ConnectionSessionState build() {
    final service = _service;

    final subscriptions = [
      service.connectionStream.listen((status) {
        // The server status is authoritative, so absent ids and messages are
        // cleared rather than kept.
        state = ConnectionSessionState(
          isConnected: status.isConnected,
          isConnecting: state.isConnecting,
          userId: status.userId,
          roomId: status.roomId,
          serverUrl: service.serverUrl,
          roomUsers: status.roomUsers,
          lastError: state.lastError,
          statusMessage: status.message,
        );
      }),
      service.roomUsersStream.listen(
        (users) => state = state.copyWith(roomUsers: users),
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

    // The service may already be connected when this is first read.
    return ConnectionSessionState(
      isConnected: service.isConnected,
      userId: service.currentUserId,
      roomId: service.currentRoomId,
      serverUrl: service.serverUrl,
      roomUsers: service.roomUsers,
    );
  }

  Future<bool> connectToServer({
    required String serverUrl,
    required String roomId,
    required String userId,
  }) async {
    state = state.copyWith(isConnecting: true, clearError: true);

    final success = await _service.connectToServer(
      serverUrl: serverUrl,
      roomId: roomId,
      userId: userId,
    );

    state = state.copyWith(isConnecting: false, serverUrl: _service.serverUrl);
    return success;
  }

  Future<void> leaveRoom() => _service.leaveRoom();

  Future<void> disconnect() async {
    await _service.disconnect();
    // The service forgets the URL after it has emitted its final status.
    state = state.copyWith(clearServerUrl: true);
  }

  void clearLastError() => state = state.copyWith(clearError: true);
}
