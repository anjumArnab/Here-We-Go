import 'package:latlong2/latlong.dart';

/// The device's own position and permission state.
class UserLocationState {
  const UserLocationState({
    this.currentLocation,
    this.isLoadingLocation = false,
    this.locationPermissionGranted = false,
    this.locationError,
    this.isTracking = false,
  });

  final LatLng? currentLocation;
  final bool isLoadingLocation;
  final bool locationPermissionGranted;
  final String? locationError;
  final bool isTracking;

  UserLocationState copyWith({
    LatLng? currentLocation,
    bool? isLoadingLocation,
    bool? locationPermissionGranted,
    String? locationError,
    bool? isTracking,
    bool clearError = false,
  }) {
    return UserLocationState(
      currentLocation: currentLocation ?? this.currentLocation,
      isLoadingLocation: isLoadingLocation ?? this.isLoadingLocation,
      locationPermissionGranted:
          locationPermissionGranted ?? this.locationPermissionGranted,
      locationError: clearError ? null : (locationError ?? this.locationError),
      isTracking: isTracking ?? this.isTracking,
    );
  }
}
