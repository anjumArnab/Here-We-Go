import '../data/user_location.dart';

/// Locations other users have shared in the joined room.
class LocationState {
  const LocationState({
    this.userLocations = const {},
    this.lastLocationUpdate,
    this.lastError,
    this.isInitialized = false,
  });

  final Map<String, UserLocation> userLocations;
  final UserLocation? lastLocationUpdate;
  final String? lastError;
  final bool isInitialized;

  LocationState copyWith({
    Map<String, UserLocation>? userLocations,
    UserLocation? lastLocationUpdate,
    String? lastError,
    bool? isInitialized,
    bool clearError = false,
    bool clearLastLocationUpdate = false,
  }) {
    return LocationState(
      userLocations: userLocations ?? this.userLocations,
      lastLocationUpdate:
          clearLastLocationUpdate
              ? null
              : (lastLocationUpdate ?? this.lastLocationUpdate),
      lastError: clearError ? null : (lastError ?? this.lastError),
      isInitialized: isInitialized ?? this.isInitialized,
    );
  }
}
