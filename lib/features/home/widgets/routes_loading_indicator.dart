import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../routing/providers/route_provider.dart';

/// Small "Loading Routes..." badge pinned to the top-left of the map.
/// Must be placed inside a [Stack].
class RoutesLoadingIndicator extends ConsumerWidget {
  const RoutesLoadingIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(
      routeProvider.select((s) => s.isLoadingRoutes),
    );

    if (!isLoading) return const SizedBox.shrink();

    return Positioned(
      top: AppTheme.position,
      left: AppTheme.position,
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingSmall + 4),
        decoration: BoxDecoration(
          color: AppTheme.cardWhite,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          boxShadow: [AppTheme.lightShadow],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppTheme.infoBlue,
              ),
            ),
            SizedBox(width: AppTheme.spacingSmall),
            Text(
              'Loading Routes...',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.infoBlue,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
