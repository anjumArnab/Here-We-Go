import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/providers/service_providers.dart';
import '../../location/data/user_location.dart';
import '../data/navigation_service.dart';
import 'navigation_ui_state.dart';

final navigationProvider =
    NotifierProvider<NavigationNotifier, NavigationUiState>(
      NavigationNotifier.new,
    );

class NavigationNotifier extends Notifier<NavigationUiState> {
  NavigationService get _service => ref.read(navigationServiceProvider);

  @override
  NavigationUiState build() {
    final service = _service;

    final subscriptions = [
      service.stateStream.listen((navigation) {
        state = state.copyWith(
          navigation: navigation,
          // A fresh arrival must be announced again.
          arrivedFlagShown: navigation.hasArrived ? false : null,
        );
      }),
      service.metricsStream.listen(
        (metrics) => state = state.copyWith(metrics: metrics),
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

    return NavigationUiState.idle();
  }

  Future<bool> startNavigation({
    required UserLocation destination,
    required LatLng currentLocation,
    required String destinationUserId,
  }) async {
    state = state.copyWith(clearError: true, arrivedFlagShown: false);

    return _service.startNavigation(
      destination: destination,
      currentLocation: currentLocation,
      destinationUserId: destinationUserId,
    );
  }

  /// Update the destination when it moves.
  Future<void> updateDestination(UserLocation newDestination) =>
      _service.updateDestination(newDestination);

  Future<void> stopNavigation() async {
    await _service.stopNavigation();
    state = state.copyWith(arrivedFlagShown: false, clearMetrics: true);
  }

  void resetArrivalFlag() => state = state.copyWith(arrivedFlagShown: true);

  void clearLastError() => state = state.copyWith(clearError: true);
}
