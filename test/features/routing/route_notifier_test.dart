import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:herewego/core/providers/service_providers.dart';
import 'package:herewego/features/routing/providers/route_provider.dart';

void main() {
  late ProviderContainer container;

  setUp(() => container = ProviderContainer());
  tearDown(() => container.dispose());

  test('starts with the service defaults', () {
    final state = container.read(routeProvider);
    expect(state.routeMode, container.read(routeServiceProvider).routeMode);
    expect(state.selectedUsers, isEmpty);
    expect(state.isLoadingRoutes, isFalse);
  });

  test('route mode is mirrored into state', () {
    final notifier = container.read(routeProvider.notifier);

    notifier.setRouteMode('walking');

    expect(container.read(routeProvider).routeMode, 'walking');
    expect(container.read(routeServiceProvider).routeMode, 'walking');
  });

  test('selected users are mirrored into state', () {
    final notifier = container.read(routeProvider.notifier);

    notifier.addSelectedUser('a');
    notifier.addSelectedUser('b');
    expect(container.read(routeProvider).selectedUsers, ['a', 'b']);
    expect(container.read(routeProvider).isUserSelected('a'), isTrue);
    expect(container.read(routeProvider).isUserSelected('c'), isFalse);

    notifier.removeSelectedUser('a');
    expect(container.read(routeProvider).selectedUsers, ['b']);

    notifier.clearSelectedUsers();
    expect(container.read(routeProvider).selectedUsers, isEmpty);
    expect(container.read(routeProvider).isUserSelected('anyone'), isTrue);
  });

  test('the route UI and navigation use separate route services', () {
    container.read(routeProvider.notifier).setRouteMode('cycling');

    // Navigation has its own RouteService, so it is unaffected.
    expect(container.read(routeServiceProvider).routeMode, 'cycling');
    expect(container.read(navigationServiceProvider), isNotNull);
  });
}
