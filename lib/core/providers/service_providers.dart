import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/chat/data/chat_service.dart';
import '../../features/connection/data/connection_service.dart';
import '../../features/location/data/location_service.dart';
import '../../features/location/data/user_location_handler.dart';
import '../../features/navigation/data/navigation_service.dart';
import '../../features/routing/data/route_service.dart';
import '../constants/api_constants.dart';
import '../network/api_client.dart';
import '../network/socket_client.dart';
import '../services/notification_service.dart';

// Dependency graph for the app's services. Notifiers read these through `ref`,
// and tests replace any of them with `overrideWithValue`.

final socketClientProvider = Provider<SocketClient>((ref) {
  final client = SocketClient();
  ref.onDispose(client.disconnect);
  return client;
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(baseUrl: ApiConstants.osrmBaseUrl);
  ref.onDispose(client.dispose);
  return client;
});

/// `main` overrides this with an already initialized instance.
final notificationServiceProvider = Provider<NotificationService>((ref) {
  final service = NotificationService();
  ref.onDispose(service.dispose);
  return service;
});

final connectionServiceProvider = Provider<ConnectionService>((ref) {
  final service = ConnectionService(ref.watch(socketClientProvider));
  ref.onDispose(service.dispose);
  return service;
});

final locationServiceProvider = Provider<LocationService>((ref) {
  final service = LocationService(ref.watch(socketClientProvider));
  ref.onDispose(service.dispose);
  return service;
});

final chatServiceProvider = Provider<ChatService>((ref) {
  final service = ChatService(
    ref.watch(socketClientProvider),
    ref.watch(notificationServiceProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

final userLocationHandlerProvider = Provider<UserLocationHandler>((ref) {
  final handler = UserLocationHandler();
  ref.onDispose(handler.dispose);
  return handler;
});

/// Backs the route UI. Keeps its own mode, selected users and cache.
final routeServiceProvider = Provider<RouteService>((ref) {
  final service = RouteService(apiClient: ref.watch(apiClientProvider));
  ref.onDispose(service.dispose);
  return service;
});

/// [NavigationService] deliberately gets its own [RouteService] instead of
/// sharing [routeServiceProvider]: the two used separate instances before, and
/// sharing would couple the route mode and cache of navigation and the route UI.
final navigationServiceProvider = Provider<NavigationService>((ref) {
  final routes = RouteService(apiClient: ref.watch(apiClientProvider));
  final service = NavigationService(routes);
  ref.onDispose(service.dispose);
  return service;
});
