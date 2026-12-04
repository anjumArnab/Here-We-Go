import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/providers/service_providers.dart';
import '../../location/data/user_location.dart';
import '../data/route_info.dart';
import '../data/route_service.dart';
import 'route_state.dart';

final routeProvider = NotifierProvider<RouteNotifier, RouteState>(
  RouteNotifier.new,
);

class RouteNotifier extends Notifier<RouteState> {
  RouteService get _service => ref.read(routeServiceProvider);

  @override
  RouteState build() {
    // Mode and selection live in the service; mirror them into state so
    // widgets rebuild when they change.
    return RouteState(
      routeMode: _service.routeMode,
      selectedUsers: _service.selectedUsers,
    );
  }

  void setRouteMode(String mode) {
    _service.setRouteMode(mode);
    state = state.copyWith(routeMode: _service.routeMode);
  }

  void setSelectedUsers(List<String> users) {
    _service.setSelectedUsers(users);
    state = state.copyWith(selectedUsers: _service.selectedUsers);
  }

  void addSelectedUser(String userId) {
    _service.addSelectedUser(userId);
    state = state.copyWith(selectedUsers: _service.selectedUsers);
  }

  void removeSelectedUser(String userId) {
    _service.removeSelectedUser(userId);
    state = state.copyWith(selectedUsers: _service.selectedUsers);
  }

  void clearSelectedUsers() {
    _service.clearSelectedUsers();
    state = state.copyWith(selectedUsers: _service.selectedUsers);
  }

  Future<void> generateRoutes({
    required LatLng currentLocation,
    required Map<String, UserLocation> userLocations,
    required String? currentUserId,
  }) async {
    state = state.copyWith(isLoadingRoutes: true, clearError: true);

    try {
      final routes = await _service.generateRoutes(
        currentLocation: currentLocation,
        userLocations: userLocations,
        currentUserId: currentUserId,
      );

      state = state.copyWith(currentRoutes: routes, isLoadingRoutes: false);
    } catch (e) {
      state = state.copyWith(
        routeError: e.toString(),
        isLoadingRoutes: false,
        currentRoutes: const [],
      );
    }
  }

  void clearRoutes() => state = state.copyWith(currentRoutes: const []);

  RouteInfo getRouteInfo({
    required String userId,
    required UserLocation userLocation,
    required LatLng currentLocation,
  }) {
    return _service.getRouteInfo(
      userId: userId,
      userLocation: userLocation,
      currentLocation: currentLocation,
    );
  }

  double calculateDistance(LatLng from, LatLng to) =>
      _service.calculateDistance(from, to);

  void clearCache() => _service.clearCache();

  void clearRouteError() => state = state.copyWith(clearError: true);
}
