import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:herewego/core/network/api_client.dart';
import 'package:herewego/core/providers/service_providers.dart';
import 'package:herewego/features/location/data/user_location.dart';
import 'package:herewego/features/navigation/data/navigation_metrics.dart';
import 'package:herewego/features/navigation/data/navigation_service.dart';
import 'package:herewego/features/navigation/data/navigation_state.dart';
import 'package:herewego/features/navigation/providers/navigation_provider.dart';
import 'package:herewego/features/routing/data/route_service.dart';
import 'package:latlong2/latlong.dart';

class FakeNavigationService extends NavigationService {
  FakeNavigationService()
    : super(RouteService(apiClient: ApiClient(baseUrl: 'http://localhost')));

  final states = StreamController<NavigationState>.broadcast();
  final metricsController = StreamController<NavigationMetrics>.broadcast();
  final errors = StreamController<String>.broadcast();

  @override
  Stream<NavigationState> get stateStream => states.stream;
  @override
  Stream<NavigationMetrics> get metricsStream => metricsController.stream;
  @override
  Stream<String> get errorStream => errors.stream;

  @override
  Future<void> stopNavigation() async {}
  @override
  Future<void> dispose() async {}
}

final destination = UserLocation(
  userId: 'you',
  latitude: 23.7,
  longitude: 90.4,
  timestamp: DateTime(2026).toIso8601String(),
);

NavigationState navigating() => NavigationState.navigating(
  destination: destination,
  route: const [LatLng(23.7, 90.4)],
  distanceRemaining: 1.2,
  startTime: DateTime(2026),
  destinationUserId: 'you',
);

NavigationState arrived() =>
    NavigationState.arrived(destination: destination, destinationUserId: 'you');

Future<void> pump() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeNavigationService service;
  late ProviderContainer container;

  setUp(() {
    service = FakeNavigationService();
    container = ProviderContainer(
      overrides: [navigationServiceProvider.overrideWithValue(service)],
    );
  });
  tearDown(() => container.dispose());

  test('starts idle', () {
    final state = container.read(navigationProvider);
    expect(state.isIdle, isTrue);
    expect(state.isActive, isFalse);
    expect(state.currentRoute, isNull);
  });

  test('follows the service state', () async {
    container.read(navigationProvider);

    service.states.add(navigating());
    await pump();

    final state = container.read(navigationProvider);
    expect(state.isNavigating, isTrue);
    expect(state.isActive, isTrue);
    expect(state.destinationUserId, 'you');
    expect(state.currentRoute, hasLength(1));
    expect(state.distanceRemaining, 1.2);
  });

  test('arrival is reported once until the flag is reset', () async {
    container.read(navigationProvider);

    service.states.add(arrived());
    await pump();
    expect(container.read(navigationProvider).hasArrived, isTrue);

    container.read(navigationProvider.notifier).resetArrivalFlag();
    expect(container.read(navigationProvider).hasArrived, isFalse);

    // A new arrival is announced again.
    service.states.add(navigating());
    service.states.add(arrived());
    await pump();
    expect(container.read(navigationProvider).hasArrived, isTrue);
  });

  test('stopNavigation clears metrics', () async {
    container.read(navigationProvider);
    service.metricsController.add(
      NavigationMetrics.initial(totalDistance: 1, routePoints: 2),
    );
    await pump();
    expect(container.read(navigationProvider).metrics, isNotNull);

    await container.read(navigationProvider.notifier).stopNavigation();

    expect(container.read(navigationProvider).metrics, isNull);
  });

  test('errors are stored and can be cleared', () async {
    container.read(navigationProvider);

    service.errors.add('no route');
    await pump();
    expect(container.read(navigationProvider).lastError, 'no route');

    container.read(navigationProvider.notifier).clearLastError();
    expect(container.read(navigationProvider).lastError, isNull);
  });
}
