import 'package:latlong2/latlong.dart';
import '../../location/data/user_location.dart';
import '../data/navigation_metrics.dart';
import '../data/navigation_state.dart';

/// What the UI needs to know about navigation: the service's
/// [NavigationState] plus live metrics and one-shot UI flags.
class NavigationUiState {
  const NavigationUiState({
    required this.navigation,
    this.metrics,
    this.lastError,
    this.arrivedFlagShown = false,
  });

  factory NavigationUiState.idle() =>
      NavigationUiState(navigation: NavigationState.idle());

  final NavigationState navigation;
  final NavigationMetrics? metrics;
  final String? lastError;

  /// Set once the arrival message has been shown, so it appears only once.
  final bool arrivedFlagShown;

  bool get isNavigating => navigation.isNavigating;
  bool get isRerouting => navigation.isRerouting;
  bool get isIdle => navigation.isIdle;
  bool get isActive => navigation.isActive;
  bool get hasArrived => navigation.hasArrived && !arrivedFlagShown;

  UserLocation? get destination => navigation.destination;
  String? get destinationUserId => navigation.destinationUserId;
  List<LatLng>? get currentRoute =>
      navigation.currentRoute.isEmpty ? null : navigation.currentRoute;
  double get distanceRemaining => navigation.distanceRemaining;
  double? get estimatedTimeArrival => navigation.estimatedTimeArrival;

  NavigationUiState copyWith({
    NavigationState? navigation,
    NavigationMetrics? metrics,
    String? lastError,
    bool? arrivedFlagShown,
    bool clearMetrics = false,
    bool clearError = false,
  }) {
    return NavigationUiState(
      navigation: navigation ?? this.navigation,
      metrics: clearMetrics ? null : (metrics ?? this.metrics),
      lastError: clearError ? null : (lastError ?? this.lastError),
      arrivedFlagShown: arrivedFlagShown ?? this.arrivedFlagShown,
    );
  }
}
