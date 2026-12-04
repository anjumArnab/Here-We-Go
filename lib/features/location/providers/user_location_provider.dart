import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/providers/service_providers.dart';
import '../../map/data/map_marker_data.dart';
import '../data/location_result.dart';
import '../data/user_location.dart';
import '../data/user_location_handler.dart';
import 'user_location_state.dart';

final userLocationProvider =
    NotifierProvider<UserLocationNotifier, UserLocationState>(
      UserLocationNotifier.new,
    );

class UserLocationNotifier extends Notifier<UserLocationState> {
  UserLocationHandler get _handler => ref.read(userLocationHandlerProvider);

  StreamSubscription<LatLng>? _trackingSubscription;

  @override
  UserLocationState build() {
    ref.onDispose(() {
      _trackingSubscription?.cancel();
      _trackingSubscription = null;
      _handler.stopContinuousTracking();
    });

    return UserLocationState(currentLocation: _handler.currentLocation);
  }

  Future<LocationResult> getCurrentLocation() async {
    state = state.copyWith(isLoadingLocation: true, clearError: true);

    final result = await _handler.getCurrentLocation();

    // The handler falls back to a default location on failure, so the current
    // location is set either way.
    state = UserLocationState(
      currentLocation: _handler.currentLocation,
      isLoadingLocation: false,
      locationPermissionGranted: result.isSuccess,
      locationError: result.isSuccess ? null : result.error,
      isTracking: state.isTracking,
    );
    return result;
  }

  LocationResult setDefaultLocation() {
    final result = _handler.setDefaultLocation();
    state = state.copyWith(
      currentLocation: _handler.currentLocation,
      locationPermissionGranted: false,
    );
    return result;
  }

  /// Start continuous location tracking. Returns null without permission.
  Stream<LatLng>? startContinuousTracking({
    Duration interval = const Duration(seconds: 5),
    int distanceFilter = 5,
    void Function(LatLng)? onLocationUpdate,
  }) {
    if (!state.locationPermissionGranted) {
      state = state.copyWith(locationError: 'Location permission not granted');
      return null;
    }

    // Stop any existing tracking
    stopContinuousTracking();

    state = state.copyWith(isTracking: true);

    final stream = _handler.startContinuousTracking(
      interval: interval,
      distanceFilter: distanceFilter,
    );

    _trackingSubscription = stream.listen(
      (location) {
        state = state.copyWith(currentLocation: location);
        onLocationUpdate?.call(location);
      },
      onError: (Object error) {
        state = state.copyWith(
          locationError: 'Location tracking error: $error',
          isTracking: false,
        );
      },
      onDone: () => state = state.copyWith(isTracking: false),
    );

    return stream;
  }

  void stopContinuousTracking() {
    _trackingSubscription?.cancel();
    _trackingSubscription = null;

    _handler.stopContinuousTracking();

    state = state.copyWith(isTracking: false);
  }

  Future<bool> hasLocationPermission() => _handler.hasLocationPermission();

  Future<bool> isLocationServiceEnabled() => _handler.isLocationServiceEnabled();

  Future<void> refreshPermissionStatus() async {
    final granted = await hasLocationPermission();
    state = state.copyWith(locationPermissionGranted: granted);
  }

  List<MapMarkerData> generateUserMarkerData({
    required Map<String, UserLocation> userLocations,
    required String? currentUserId,
  }) {
    return _handler.generateUserMarkerData(
      userLocations: userLocations,
      currentUserId: currentUserId,
      hasLocationPermission: state.locationPermissionGranted,
    );
  }

  LatLng getFocusLocationForUser(UserLocation userLocation) =>
      _handler.getFocusLocationForUser(userLocation);

  LatLng? getFocusLocationForCurrent() => _handler.getFocusLocationForCurrent();

  String formatTimestamp(String timestamp) => _handler.formatTimestamp(timestamp);

  void clearLocationError() => state = state.copyWith(clearError: true);
}
