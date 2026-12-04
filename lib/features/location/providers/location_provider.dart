import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/service_providers.dart';
import '../data/location_service.dart';
import '../data/user_location.dart';
import 'location_state.dart';

final locationProvider = NotifierProvider<LocationNotifier, LocationState>(
  LocationNotifier.new,
);

class LocationNotifier extends Notifier<LocationState> {
  LocationService get _service => ref.read(locationServiceProvider);

  @override
  LocationState build() {
    final service = _service;

    final subscriptions = [
      service.allLocationsStream.listen(
        (locations) => state = state.copyWith(userLocations: locations),
      ),
      service.locationUpdateStream.listen(
        (location) => state = state.copyWith(lastLocationUpdate: location),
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

    return const LocationState();
  }

  /// Start sharing in the joined room.
  void initialize({required String roomId, required String userId}) {
    _service.initialize(roomId: roomId, userId: userId);
    state = state.copyWith(
      isInitialized: true,
      userLocations: _service.userLocations,
    );
  }

  Future<bool> shareLocation({
    required double latitude,
    required double longitude,
  }) {
    return _service.shareLocation(latitude: latitude, longitude: longitude);
  }

  Future<void> requestAllLocations() => _service.requestAllLocations();

  UserLocation? getUserLocation(String userId) =>
      _service.getUserLocation(userId);

  UserLocation? getMyLocation() => _service.getMyLocation();

  void clearLocations() {
    _service.clearLocations();
    state = state.copyWith(userLocations: const {});
  }

  /// Forget the room, e.g. after disconnecting.
  void reset() {
    _service.reset();
    state = const LocationState();
  }

  void clearLastError() => state = state.copyWith(clearError: true);

  void clearLastLocationUpdate() =>
      state = state.copyWith(clearLastLocationUpdate: true);
}
