import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../location/providers/location_provider.dart';
import '../../navigation/providers/navigation_provider.dart';

/// App bar button that shows or hides routes to the other users.
class RouteToggleButton extends ConsumerWidget {
  final bool showRoutes;
  final VoidCallback onToggle;

  const RouteToggleButton({
    super.key,
    required this.showRoutes,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasUsers = ref.watch(
      locationProvider.select((s) => s.userLocations.isNotEmpty),
    );
    final isNavigating = ref.watch(
      navigationProvider.select((s) => s.isActive),
    );

    return Container(
      margin: const EdgeInsets.only(right: AppTheme.spacingSmall),
      decoration: BoxDecoration(
        color: showRoutes ? AppTheme.primaryGreen : AppTheme.cardWhite,
        shape: BoxShape.circle,
        boxShadow: [AppTheme.lightShadow],
      ),
      child: IconButton(
        onPressed: (hasUsers && !isNavigating) ? onToggle : null,
        icon: Icon(
          showRoutes ? Icons.route : Icons.route_outlined,
          color: showRoutes ? AppTheme.cardWhite : AppTheme.textDark,
        ),
        tooltip: showRoutes ? 'Hide Routes' : 'Show Routes',
      ),
    );
  }
}
