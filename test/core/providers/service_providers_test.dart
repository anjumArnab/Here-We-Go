import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:herewego/core/network/socket_client.dart';
import 'package:herewego/core/providers/service_providers.dart';

void main() {
  // NotificationService registers a WidgetsBindingObserver.
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;

  setUp(() => container = ProviderContainer());
  tearDown(() => container.dispose());

  test('every service resolves', () {
    expect(container.read(socketClientProvider), isNotNull);
    expect(container.read(apiClientProvider), isNotNull);
    expect(container.read(connectionServiceProvider), isNotNull);
    expect(container.read(locationServiceProvider), isNotNull);
    expect(container.read(chatServiceProvider), isNotNull);
    expect(container.read(userLocationHandlerProvider), isNotNull);
    expect(container.read(routeServiceProvider), isNotNull);
    expect(container.read(navigationServiceProvider), isNotNull);
  });

  test('stateful services are shared', () {
    expect(
      container.read(connectionServiceProvider),
      same(container.read(connectionServiceProvider)),
    );
    expect(
      container.read(socketClientProvider),
      same(container.read(socketClientProvider)),
    );
  });

  test('a service provider can be overridden', () {
    final socket = SocketClient();
    final overridden = ProviderContainer(
      overrides: [socketClientProvider.overrideWithValue(socket)],
    );
    addTearDown(overridden.dispose);

    expect(overridden.read(socketClientProvider), same(socket));
  });
}
