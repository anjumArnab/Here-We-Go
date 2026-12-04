import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../location/providers/location_provider.dart';
import '../../../shared/widgets/app_chip_button.dart';

/// Row of quick-action chips ("All of Us", "Refresh", "Me") over the map.
class MapQuickActions extends ConsumerWidget {
  final VoidCallback onShowAll;
  final VoidCallback onRefresh;
  final VoidCallback onMyLocation;

  const MapQuickActions({
    super.key,
    required this.onShowAll,
    required this.onRefresh,
    required this.onMyLocation,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasLocations = ref.watch(
      locationProvider.select((s) => s.userLocations.isNotEmpty),
    );

    return Row(
      children: [
        if (hasLocations) AppChipButton(label: 'All of Us', onTap: onShowAll),
        const SizedBox(width: 10),
        AppChipButton(label: 'Refresh', onTap: onRefresh),
        const SizedBox(width: 10),
        AppChipButton(label: 'Me', onTap: onMyLocation),
      ],
    );
  }
}
