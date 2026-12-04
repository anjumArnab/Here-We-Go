/// App-wide tunable values that are not tied to a single widget.
class AppConstants {
  AppConstants._();

  // Socket connection

  /// Server URL prefilled in the connect form. Defaults to the Android
  /// emulator's alias for the host PC; override it at build time:
  /// `flutter run --dart-define=SERVER_URL=https://xxxx.ngrok-free.app`
  static const String defaultServerUrl = String.fromEnvironment(
    'SERVER_URL',
    defaultValue: 'http://10.0.2.2:3000',
  );

  static const int socketReconnectionAttempts = 5;
  static const int socketReconnectionDelayMs = 1000;
  static const int socketTimeoutMs = 10000;
  static const Duration joinRoomTimeout = Duration(seconds: 15);

  // Navigation
  static const double deviationThresholdMeters = 50.0;
  static const double arrivalThresholdMeters = 10.0;
  static const Duration rerouteDebounce = Duration(seconds: 15);
  static const Duration metricsUpdateInterval = Duration(seconds: 2);
}
