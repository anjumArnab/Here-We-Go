import '../data/route_data.dart';

class RouteState {
  const RouteState({
    this.isLoadingRoutes = false,
    this.currentRoutes = const [],
    this.routeError,
    this.routeMode = 'driving',
    this.selectedUsers = const [],
  });

  final bool isLoadingRoutes;
  final List<RouteData> currentRoutes;
  final String? routeError;
  final String routeMode;
  final List<String> selectedUsers;

  /// With no explicit selection every user counts as selected.
  bool isUserSelected(String userId) =>
      selectedUsers.isEmpty || selectedUsers.contains(userId);

  RouteState copyWith({
    bool? isLoadingRoutes,
    List<RouteData>? currentRoutes,
    String? routeError,
    String? routeMode,
    List<String>? selectedUsers,
    bool clearError = false,
  }) {
    return RouteState(
      isLoadingRoutes: isLoadingRoutes ?? this.isLoadingRoutes,
      currentRoutes: currentRoutes ?? this.currentRoutes,
      routeError: clearError ? null : (routeError ?? this.routeError),
      routeMode: routeMode ?? this.routeMode,
      selectedUsers: selectedUsers ?? this.selectedUsers,
    );
  }
}
