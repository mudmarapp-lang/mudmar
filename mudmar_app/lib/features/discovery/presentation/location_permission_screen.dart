import '../../../l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/design/app_theme.dart';
import '../../../core/design/design_asset.dart';
import '../../../core/location/location_service.dart';
import 'discovery_controller.dart';
import 'widgets/discovery_shell.dart';

class LocationPermissionScreen extends ConsumerWidget {
  const LocationPermissionScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = ref.watch(locationProvider);
    return DiscoveryShell(
      navigation: false,
      child: Column(
        children: [
          PageHeading(context.l10n.placesNearYou2),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.soft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 88,
                          height: 88,
                          decoration: const BoxDecoration(
                            color: AppColors.paper,
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: DesignAsset('map_permissionPin', size: 44),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          context.l10n.findSportsVenuesAroundYou,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: AppColors.brand,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context
                              .l10n
                              .allowLocationAccessWhileSearchingNorChoose,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.6,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: location.loading
                        ? null
                        : () async {
                            await ref.read(locationProvider.notifier).locate();
                            if (!context.mounted) return;
                            if (ref.read(locationProvider).point != null) {
                              context.canPop()
                                  ? context.pop()
                                  : context.go('/map');
                            }
                          },
                    child: Text(
                      location.loading
                          ? context.l10n.findingYourLocation
                          : context.l10n.allowLocationAccess,
                    ),
                  ),
                  if (location.failure != null) ...[
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        location.failure!.message(context.l10n),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (location.failure!.problem ==
                            LocationProblem.deniedForever ||
                        location.failure!.problem == LocationProblem.disabled)
                      TextButton(
                        onPressed: () => ref
                            .read(locationServiceProvider)
                            .openSettings(
                              app:
                                  location.failure!.problem ==
                                  LocationProblem.deniedForever,
                            ),
                        child: Text(context.l10n.openSettings),
                      ),
                  ],
                  const SizedBox(height: 16),
                  InformationRow(
                    title: context.l10n.searchOnTheMap,
                    detail: context.l10n.searchByCityOrNeighbourhood,
                    center: true,
                    onTap: () => context.pushReplacement('/map'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
