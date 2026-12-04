/// Immutable snapshot of the server connection. Named "Session" to avoid
/// clashing with Flutter's `ConnectionState`.
class ConnectionSessionState {
  const ConnectionSessionState({
    this.isConnected = false,
    this.isConnecting = false,
    this.userId,
    this.roomId,
    this.serverUrl,
    this.roomUsers = const [],
    this.lastError,
    this.statusMessage,
  });

  final bool isConnected;
  final bool isConnecting;
  final String? userId;
  final String? roomId;
  final String? serverUrl;
  final List<String> roomUsers;
  final String? lastError;
  final String? statusMessage;

  /// Omitted fields keep their value. Use the `clear*` flags to reset a
  /// nullable field to null.
  ConnectionSessionState copyWith({
    bool? isConnected,
    bool? isConnecting,
    String? userId,
    String? roomId,
    String? serverUrl,
    List<String>? roomUsers,
    String? lastError,
    String? statusMessage,
    bool clearUserId = false,
    bool clearRoomId = false,
    bool clearServerUrl = false,
    bool clearError = false,
    bool clearStatusMessage = false,
  }) {
    return ConnectionSessionState(
      isConnected: isConnected ?? this.isConnected,
      isConnecting: isConnecting ?? this.isConnecting,
      userId: clearUserId ? null : (userId ?? this.userId),
      roomId: clearRoomId ? null : (roomId ?? this.roomId),
      serverUrl: clearServerUrl ? null : (serverUrl ?? this.serverUrl),
      roomUsers: roomUsers ?? this.roomUsers,
      lastError: clearError ? null : (lastError ?? this.lastError),
      statusMessage:
          clearStatusMessage ? null : (statusMessage ?? this.statusMessage),
    );
  }
}
