import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../map/data/map_marker_data.dart';
import '../../chat/providers/chat_provider.dart';
import '../../connection/providers/connection_provider.dart';
import '../../navigation/providers/navigation_provider.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../../navigation/widgets/navigation_metrics_panel.dart';
import '../../../core/theme/app_theme.dart';
import '../../map/views/app_map.dart';
import '../../location/providers/location_provider.dart';
import '../../routing/providers/route_provider.dart';
import '../../location/providers/user_location_provider.dart';
import '../../location/data/user_location.dart';
import '../widgets/chat_action_button.dart';
import '../widgets/info_row.dart';
import '../widgets/map_loading_view.dart';
import '../widgets/map_quick_actions.dart';
import '../widgets/route_toggle_button.dart';
import '../widgets/routes_loading_indicator.dart';
import '../widgets/user_info_dialog.dart';
import '../widgets/interactive_pane.dart';

class Homepage extends ConsumerStatefulWidget {
  const Homepage({super.key});

  @override
  ConsumerState<Homepage> createState() => _HomepageState();
}

class _HomepageState extends ConsumerState<Homepage> {
  final AppMapController _mapController = AppMapController();
  List<MapMarkerData> _markers = [];
  List<Polyline> _polylines = [];

  // Store marker index to user mapping for click handling
  Map<int, MapEntry<String, UserLocation>> _markerIndexMap = {};

  // InteractivePane state
  final TextEditingController _serverUrlController = TextEditingController();
  final TextEditingController _roomIdController = TextEditingController();
  final TextEditingController _userIdController = TextEditingController();
  bool _isExpanded = true;
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Route display settings
  bool _showRoutes = false;

  // Prevents zoom reset on updates
  bool _hasInitializedMap = false;

  @override
  void initState() {
    super.initState();
    _serverUrlController.text = AppConstants.defaultServerUrl;
    _setupListeners();
    // Riverpod, like any listenable state, must not change while the widget
    // tree is building, so wait until the first frame is done.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_initializeApp());
    });
  }

  Future<void> _initializeApp() async {
    // Get current location
    await _getCurrentLocation();
    if (!mounted) return;

    // Check if already connected
    if (ref.read(connectionProvider).isConnected) {
      unawaited(ref.read(locationProvider.notifier).requestAllLocations());
    }
  }

  // Listen for navigation changes and for the destination user moving.
  // `listenManual` subscriptions are closed automatically on dispose.
  void _setupListeners() {
    ref.listenManual(navigationProvider, (_, navigation) {
      if (!mounted) return;

      // Update routes when navigation state changes
      if (navigation.isNavigating || navigation.isRerouting) {
        unawaited(_updateNavigationRoute());
      } else if (navigation.isIdle) {
        // Navigation stopped, restore regular routes if enabled
        if (_showRoutes) {
          unawaited(_updateRoutes());
        } else {
          setState(() {
            _polylines.clear();
          });
        }
      }

      // Show arrival notification
      if (navigation.hasArrived) {
        AppSnackBar.showSuccess(context, 'You have arrived at destination!');
        ref.read(navigationProvider.notifier).resetArrivalFlag();
      }

      // Show rerouting notification
      if (navigation.isRerouting) {
        AppSnackBar.showInfo(context, 'Recalculating route...');
      }
    });

    // Listen to location updates for destination user
    ref.listenManual(locationProvider, (_, _) {
      if (!mounted) return;

      final navigation = ref.read(navigationProvider);
      if (!navigation.isActive) return;

      // Check if destination user location updated
      final destinationUserId = navigation.destinationUserId;
      if (destinationUserId == null) return;

      final updatedLocation = ref
          .read(locationProvider.notifier)
          .getUserLocation(destinationUserId);
      final currentDestination = navigation.destination;
      if (updatedLocation == null || currentDestination == null) return;

      // Check if destination moved more than 20 meters
      final latDiff = (updatedLocation.latitude - currentDestination.latitude)
          .abs();
      final lngDiff = (updatedLocation.longitude - currentDestination.longitude)
          .abs();
      final moved = (latDiff > 0.0002 || lngDiff > 0.0002); // around 20 meters

      if (moved) {
        unawaited(
          ref.read(navigationProvider.notifier).updateDestination(
            updatedLocation,
          ),
        );
      }
    });
  }

  Future<void> _handleConnect() async {
    if (_serverUrlController.text.isEmpty ||
        _roomIdController.text.isEmpty ||
        _userIdController.text.isEmpty) {
      AppSnackBar.showWarning(context, 'Please fill all fields');
      return;
    }

    final roomId = _roomIdController.text.trim();
    final userId = _userIdController.text.trim();

    final success = await ref
        .read(connectionProvider.notifier)
        .connectToServer(
          serverUrl: _serverUrlController.text.trim(),
          roomId: roomId,
          userId: userId,
        );

    if (mounted && success) {
      ref
          .read(locationProvider.notifier)
          .initialize(roomId: roomId, userId: userId);
      ref.read(chatProvider.notifier).initialize(roomId: roomId, userId: userId);
      AppSnackBar.showSuccess(context, 'Connected successfully!');
    }
  }

  Future<void> _handleDisconnect() async {
    final navigation = ref.read(navigationProvider.notifier);
    final connection = ref.read(connectionProvider.notifier);
    final locations = ref.read(locationProvider.notifier);
    final chat = ref.read(chatProvider.notifier);

    // Stop navigation if active
    if (ref.read(navigationProvider).isActive) {
      await navigation.stopNavigation();
    }

    await connection.disconnect();
    locations.reset();
    chat.reset();

    if (!mounted) return;
    setState(() {
      _hasInitializedMap = false;
    });
  }

  Future<void> _getCurrentLocation() async {
    final result =
        await ref.read(userLocationProvider.notifier).getCurrentLocation();

    if (mounted) {
      if (!result.isSuccess && result.error != null) {
        AppSnackBar.showError(context, result.error!);
      }

      final currentLocation = ref.read(userLocationProvider).currentLocation;
      if (currentLocation != null) {
        unawaited(_mapController.move(currentLocation, 15.0));
      }

      _updateUserMarkers();
    }
  }

  void _updateUserMarkers() {
    final userLocation = ref.read(userLocationProvider);
    final userLocations = ref.read(locationProvider).userLocations;
    final currentUserId = ref.read(connectionProvider).userId;

    try {
      final markers = ref
          .read(userLocationProvider.notifier)
          .generateUserMarkerData(
            userLocations: userLocations,
            currentUserId: currentUserId,
          );

      // Create index map for marker clicks
      Map<int, MapEntry<String, UserLocation>> indexMap = {};
      int markerIndex = 0;

      // First marker is current user if location permission is granted
      if (userLocation.locationPermissionGranted) {
        markerIndex++;
      }

      // Add mappings for other user markers
      userLocations.forEach((userId, location) {
        if (userId != currentUserId) {
          indexMap[markerIndex] = MapEntry(userId, location);
          markerIndex++;
        }
      });

      setState(() {
        _markers = markers;
        _markerIndexMap = indexMap;
      });

      // Only zoom on initial load
      if (!_hasInitializedMap && userLocations.length > 1) {
        _hasInitializedMap = true;
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            _showAllLocations();
          }
        });
      }
    } catch (e) {
      AppSnackBar.showError(context, 'Error updating markers: $e');
    }
  }

  // Update navigation route
  Future<void> _updateNavigationRoute() async {
    final navigation = ref.read(navigationProvider);

    if (!navigation.isActive) {
      setState(() {
        _polylines.clear();
      });
      return;
    }

    final navRoute = navigation.currentRoute;
    if (navRoute == null || navRoute.isEmpty) return;

    setState(() {
      _polylines = [
        Polyline(
          points: navRoute,
          color: AppTheme.navigationBlue,
          strokeWidth: 6.0,
        ),
      ];
    });
  }

  Future<void> _updateRoutes() async {
    // If navigating, do not show regular routes
    if (ref.read(navigationProvider).isActive) {
      return;
    }

    final currentLocation = ref.read(userLocationProvider).currentLocation;
    final userLocations = ref.read(locationProvider).userLocations;
    final routes = ref.read(routeProvider.notifier);

    if (!_showRoutes || currentLocation == null || userLocations.isEmpty) {
      setState(() {
        _polylines.clear();
      });
      routes.clearRoutes();
      return;
    }

    await routes.generateRoutes(
      currentLocation: currentLocation,
      userLocations: userLocations,
      currentUserId: ref.read(connectionProvider).userId,
    );

    if (mounted) {
      final polylines =
          ref.read(routeProvider).currentRoutes.map((route) {
            return Polyline(
              points: route.points,
              color: route.color,
              strokeWidth: route.strokeWidth,
              pattern:
                  route.isDotted
                      ? const StrokePattern.dotted()
                      : const StrokePattern.solid(),
            );
          }).toList();

      setState(() {
        _polylines = polylines;
      });
    }
  }

  void _showUserInfo(String userId, UserLocation userLocation) {
    final currentLocation = ref.read(userLocationProvider).currentLocation;

    if (currentLocation == null) {
      _showUserBasicInfo(userId, userLocation);
      return;
    }

    final routeInfo = ref
        .read(routeProvider.notifier)
        .getRouteInfo(
          userId: userId,
          userLocation: userLocation,
          currentLocation: currentLocation,
        );
    final isNavigationActive = ref.read(navigationProvider).isActive;

    showDialog(
      context: context,
      builder:
          (context) => UserInfoDialog(
            userId: userId,
            details: [
              InfoRow(
                label: 'Location',
                value:
                    '${userLocation.latitude.toStringAsFixed(6)}, ${userLocation.longitude.toStringAsFixed(6)}',
              ),
              InfoRow(label: 'Last Updated', value: routeInfo.lastUpdated),
              InfoRow(
                label: 'Direct Distance',
                value: routeInfo.directDistance,
              ),
              if (_showRoutes) ...[
                const Divider(color: AppTheme.gray200),
                InfoRow(label: 'Travel Mode', value: routeInfo.travelMode),
              ],
            ],
            onNavigate:
                isNavigationActive
                    ? null
                    : () => _startNavigation(userId, userLocation),
          ),
    );
  }

  // Start navigation to selected user
  Future<void> _startNavigation(String userId, UserLocation destination) async {
    final userLocation = ref.read(userLocationProvider);
    final currentLocation = userLocation.currentLocation;

    if (currentLocation == null) {
      AppSnackBar.showError(context, 'Current location not available');
      return;
    }

    // Check location permission
    if (!userLocation.locationPermissionGranted) {
      AppSnackBar.showError(
        context,
        'Location permission required for navigation',
      );
      return;
    }

    final success = await ref
        .read(navigationProvider.notifier)
        .startNavigation(
          destination: destination,
          currentLocation: currentLocation,
          destinationUserId: userId,
        );

    if (mounted) {
      if (success) {
        ref.read(userLocationProvider.notifier).startContinuousTracking(
          onLocationUpdate: (location) {
            // Update markers on each location update
            _updateUserMarkers();
            // Move camera to current location during navigation
            _mapController.move(location, 16.0, offsetY: 150);
          },
        );

        // Hide routes toggle if enabled
        if (_showRoutes) {
          setState(() {
            _showRoutes = false;
          });
        }

        // Update navigation route
        unawaited(_updateNavigationRoute());

        AppSnackBar.showSuccess(context, 'Navigation started to $userId');
      } else {
        AppSnackBar.showError(context, 'Failed to start navigation');
      }
    }
  }

  // Stop navigation
  Future<void> _stopNavigation() async {
    final navigation = ref.read(navigationProvider.notifier);
    final userLocation = ref.read(userLocationProvider.notifier);

    await navigation.stopNavigation();
    userLocation.stopContinuousTracking();

    if (!mounted) return;
    setState(() {
      _polylines.clear();
    });

    AppSnackBar.showInfo(context, 'Navigation stopped');
  }

  void _showUserBasicInfo(String userId, UserLocation userLocation) {
    final lastUpdated = ref
        .read(userLocationProvider.notifier)
        .formatTimestamp(userLocation.timestamp);

    showDialog(
      context: context,
      builder:
          (context) => UserInfoDialog(
            userId: userId,
            details: [
              InfoRow(
                label: 'Location',
                value:
                    '${userLocation.latitude.toStringAsFixed(6)}, ${userLocation.longitude.toStringAsFixed(6)}',
              ),
              InfoRow(label: 'Last Updated', value: lastUpdated),
            ],
          ),
    );
  }

  void _toggleRoutes() {
    // Stop route toggle during navigation
    if (ref.read(navigationProvider).isActive) {
      AppSnackBar.showWarning(context, 'Routes disabled during navigation');
      return;
    }

    setState(() => _showRoutes = !_showRoutes);

    if (_showRoutes) {
      unawaited(_updateRoutes());
    } else {
      setState(() {
        _polylines.clear();
      });
      ref.read(routeProvider.notifier).clearRoutes();
    }
  }

  void _showAllLocations() {
    _mapController.fitBoundsWithPadding(50.0);
  }

  void _refreshData() async {
    await _getCurrentLocation();
    if (!mounted) return;

    if (ref.read(connectionProvider).isConnected) {
      unawaited(ref.read(locationProvider.notifier).requestAllLocations());
    }
  }

  // Handle marker clicks from WebView
  void _handleMarkerClick(int markerIndex) {
    final markerData = _markerIndexMap[markerIndex];
    if (markerData != null) {
      final userId = markerData.key;
      final userLocation = markerData.value;
      _showUserInfo(userId, userLocation);
    } else {
      // Check if it's the current user marker (index 0)
      if (markerIndex == 0 &&
          ref.read(userLocationProvider).locationPermissionGranted) {
        AppSnackBar.showInfo(context, 'Your Current Location');
      }
    }
  }

  Future<void> _handleSendLocation() async {
    final currentLocation = ref.read(userLocationProvider).currentLocation;

    if (currentLocation != null) {
      final success = await ref
          .read(locationProvider.notifier)
          .shareLocation(
            latitude: currentLocation.latitude,
            longitude: currentLocation.longitude,
          );

      if (mounted && success) {
        final sharedCount = ref.read(locationProvider).userLocations.length;
        AppSnackBar.showLocationSent(
          context,
          currentLocation.latitude,
          currentLocation.longitude,
          sharedCount,
        );
      }
    }
  }

  void _handleRouteModeChanged(String mode) {
    ref.read(routeProvider.notifier).setRouteMode(mode);
    if (_showRoutes) {
      unawaited(_updateRoutes());
    }
  }

  // Handle page changes in InteractivePane
  void _handlePageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
  }

  @override
  void dispose() {
    _serverUrlController.dispose();
    _roomIdController.dispose();
    _userIdController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text(
          'Here We Go',
          style: TextStyle(
            color: AppTheme.textDark,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          const ChatActionButton(),
          RouteToggleButton(showRoutes: _showRoutes, onToggle: _toggleRoutes),
        ],
      ),
      body: Consumer(
        builder: (context, ref, _) {
          final userLocation = ref.watch(userLocationProvider);
          final locations = ref.watch(locationProvider);
          final connection = ref.watch(connectionProvider);

          // Show errors if any
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;

            if (connection.lastError != null) {
              AppSnackBar.showError(context, connection.lastError!);
              ref.read(connectionProvider.notifier).clearLastError();
            }

            if (locations.lastError != null) {
              AppSnackBar.showError(context, locations.lastError!);
              ref.read(locationProvider.notifier).clearLastError();
            }
          });

          // Update markers when data changes
          if (!userLocation.isLoadingLocation) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              _updateUserMarkers();
            });
          }

          if (userLocation.isLoadingLocation ||
              userLocation.currentLocation == null) {
            return const MapLoadingView();
          }

          return SafeArea(
            child: Stack(
              children: [
                AppMap(
                  controller: _mapController,
                  initialCenter: userLocation.currentLocation!,
                  initialZoom: 15.0,
                  minZoom: 3.0,
                  maxZoom: 18.0,
                  markers: _markers,
                  polylines: _polylines,
                  onMarkerTap: (int markerIndex) {
                    _handleMarkerClick(markerIndex);
                  },
                ),

                // Navigation metrics panel
                Consumer(
                  builder: (context, ref, _) {
                    final navigation = ref.watch(navigationProvider);
                    if (!navigation.isActive) {
                      return const SizedBox.shrink();
                    }

                    return Positioned(
                      top: AppTheme.position,
                      left: AppTheme.position,
                      right: AppTheme.position,
                      child: NavigationMetricsPanel(
                        metrics: navigation.metrics,
                        isRerouting: navigation.isRerouting,
                        destinationUserId: navigation.destinationUserId,
                        onRouteModeChanged: _handleRouteModeChanged,
                        onStop: _stopNavigation,
                        onRecenter: () {
                          if (userLocation.currentLocation != null) {
                            _mapController.move(
                              userLocation.currentLocation!,
                              16.0,
                            );
                          }
                        },
                      ),
                    );
                  },
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: InteractivePane(
                    currentLocation: userLocation.currentLocation,
                    onSendLocation: _handleSendLocation,
                    serverUrlController: _serverUrlController,
                    roomIdController: _roomIdController,
                    userIdController: _userIdController,
                    onConnect: _handleConnect,
                    onDisconnect: _handleDisconnect,
                    isExpanded: _isExpanded,
                    onToggleExpand:
                        () => setState(() => _isExpanded = !_isExpanded),
                    pageController: _pageController,
                    currentPage: _currentPage,
                    onPageChanged: _handlePageChanged,
                  ),
                ),
                const RoutesLoadingIndicator(),

                MapQuickActions(
                  onShowAll: _showAllLocations,
                  onRefresh: _refreshData,
                  onMyLocation: _getCurrentLocation,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
