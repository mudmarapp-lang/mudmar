import 'dart:async';
import '../../core/design/app_theme.dart';
import '../../core/design/owner_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/owner_controls.dart';
import '../../app/providers.dart';
import '../../core/pagination/page.dart' show PageQuery;
import '../../core/pagination/paged_controller.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/paged_list.dart';
import '../../core/widgets/paged_selector.dart';
import '../../l10n/localization.dart';
import '../owner/data/owner_models.dart';
import 'owner_context.dart';
import '../places/place_widgets.dart';
import '../operations/operation_widgets.dart' show paymentLabel, accessLabel;

class OrganizationScreen extends ConsumerStatefulWidget {
  const OrganizationScreen({super.key});
  @override
  ConsumerState<OrganizationScreen> createState() => _OrganizationScreenState();
}

class _OrganizationScreenState extends ConsumerState<OrganizationScreen> {
  Timer? debounce;
  @override
  void dispose() {
    debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final workspace = ref.watch(ownerContextProvider);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            OwnerHeader(
              title: context.l10n.chooseOrganization,
              subtitle: context.l10n.organizationPickerBody,
              actions: const [LanguageButton(), SignOutButton()],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: TextField(
                maxLength: 100,
                decoration: InputDecoration(
                  hintText: context.l10n.search,
                  counterText: '',
                  prefixIcon: const Icon(Icons.search, size: 20),
                ),
                onChanged: (value) {
                  debounce?.cancel();
                  debounce = Timer(
                    const Duration(milliseconds: 300),
                    () => workspace.organizations.refresh(
                      query: PageQuery(
                        filters: {
                          if (value.trim().isNotEmpty) 'search': value.trim(),
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: PagedList<Organization>(
                controller: workspace.organizations,
                itemBuilder: (context, organization) => Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
                  child: OwnerMenuRow(
                    title: organization.name,
                    trailing: Text(
                      context.l10n.select,
                      style: const TextStyle(
                        color: AppColors.brand,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: () => workspace.selectOrganization(organization),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AccessStatusScreen extends ConsumerWidget {
  const AccessStatusScreen({super.key, required this.path});
  final String path;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(ownerContextProvider);
    final session = ref.watch(sessionProvider);
    final loading = path == '/access-loading';
    final empty = path == '/no-access';
    final denied = path == '/access-denied';
    final title = loading
        ? context.l10n.checkAccess
        : empty
        ? context.l10n.chooseOrganization
        : denied
        ? context.l10n.accessDenied
        : context.l10n.unableToLoad;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            OwnerHeader(
              title: title,
              subtitle: workspace.organization?.name,
              actions: const [LanguageButton(), SignOutButton()],
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 52, 20, 32),
                child: ListenableBuilder(
                  listenable: session,
                  builder: (context, _) => Column(
                    children: [
                      StatusView(
                        loading: loading,
                        message: loading
                            ? context.l10n.checkAccess
                            : empty
                            ? context.l10n.noAccess
                            : denied
                            ? context.l10n.accessChanged
                            : failureMessage(context, workspace.error),
                      ),
                      if (!loading) ...[
                        Text(
                          empty
                              ? context.l10n.noAccessBody
                              : denied
                              ? context.l10n.accessChangedBody
                              : context.l10n.unableToLoad,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (empty && workspace.canCreateOrganization)
                          TextButton(
                            onPressed: () => context.go('/organization/new'),
                            child: Text(context.l10n.newOrganization),
                          ),
                        OutlinedButton(
                          onPressed: () async {
                            if (await ref
                                .read(editGuardProvider)
                                .leave(context)) {
                              workspace.chooseOrganization();
                            }
                          },
                          child: Text(context.l10n.tryAnotherOrganization),
                        ),
                        if (workspace.status == OwnerContextStatus.ready)
                          TextButton(
                            onPressed: () => context.go('/'),
                            child: Text(context.l10n.home),
                          ),
                        if (session.error != null)
                          Text(failureMessage(context, session.error)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (!loading)
              OwnerActionDock(
                child: FilledButton(
                  onPressed: () => workspace.organization == null
                      ? workspace.bootstrap()
                      : workspace.refreshAccess(),
                  child: Text(context.l10n.retry),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Future<void> choosePlace(BuildContext context, WidgetRef ref) async {
  if (!await ref.read(editGuardProvider).leave(context) || !context.mounted) {
    return;
  }
  final workspace = ref.read(ownerContextProvider);
  if (!workspace.allows('places.view') || workspace.organization == null) {
    return;
  }
  final revision = workspace.revision;
  final organization = workspace.organization!.id;
  final selected = await showPagedSelector<OwnerPlace>(
    context,
    title: context.l10n.choosePlace,
    loadPage: (query) =>
        ref.read(ownerRepositoryProvider).places(organization, query),
    idOf: (place) => place.id,
    labelOf: (place) => place.name,
    selectedId: workspace.place?.id,
  );
  if (selected != null && context.mounted && workspace.revision == revision) {
    await workspace.selectPlace(selected);
  }
}

class OwnerShell extends ConsumerWidget {
  const OwnerShell({super.key, required this.path, required this.child});
  final String path;
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(ownerContextProvider);
    final destinations = <({String path, String label, String icon})>[
      (path: '/', label: context.l10n.home, icon: 'house'),
      if (workspace.allows('bookings.view'))
        (path: '/bookings', label: context.l10n.bookings, icon: 'clock'),
      if (workspace.allows('bookings.manage'))
        (path: '/requests', label: context.l10n.requestsNav, icon: 'bell'),
      if (workspace.allows('places.view'))
        (path: '/places', label: context.l10n.places, icon: 'pin'),
      (path: '/more', label: context.l10n.more, icon: 'user'),
    ];
    final selected = destinations.indexWhere(
      (destination) =>
          destination.path == path ||
          destination.path == '/places' && path.startsWith('/places/') ||
          destination.path == '/more' && path.startsWith('/organization/'),
    );
    final wide = MediaQuery.sizeOf(context).width >= 760;
    final isRoot = ['/places', '/bookings', '/more'].contains(path);
    final title = switch (path) {
      '/places' => context.l10n.placesHeading,
      '/bookings' => context.l10n.bookings,
      '/more' => context.l10n.more,
      _ => context.l10n.yourDay,
    };
    final subtitle = switch (path) {
      '/places' => context.l10n.placesSubtitle,
      '/bookings' => context.l10n.bookingsSubtitle,
      '/more' => context.l10n.moreSubtitle,
      _ => workspace.organization?.name ?? '',
    };
    final body = Column(
      children: [
        if (isRoot) ...[
          OwnerHeader(title: title, subtitle: subtitle),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    key: const Key('organization-switch'),
                    style: TextButton.styleFrom(
                      alignment: AlignmentDirectional.centerStart,
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: () async {
                      if (await ref.read(editGuardProvider).leave(context)) {
                        workspace.chooseOrganization();
                      }
                    },
                    icon: const Icon(Icons.expand_more, size: 18),
                    label: Text(
                      workspace.organization?.name ??
                          context.l10n.organizations,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (path == '/bookings' && workspace.allows('places.view'))
                  TextButton(
                    key: const Key('place-switch'),
                    onPressed: () => choosePlace(context, ref),
                    child: Text(
                      workspace.place?.name ?? context.l10n.choosePlace,
                    ),
                  ),
              ],
            ),
          ),
        ],
        Expanded(child: child),
      ],
    );
    return Scaffold(
      body: SafeArea(
        child: wide
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: selected < 0 ? 0 : selected,
                    labelType: NavigationRailLabelType.all,
                    onDestinationSelected: (index) =>
                        context.go(destinations[index].path),
                    destinations: [
                      for (final destination in destinations)
                        NavigationRailDestination(
                          icon: OwnerDesignIcon(
                            destination.icon,
                            color: AppColors.muted,
                          ),
                          selectedIcon: OwnerDesignIcon(destination.icon),
                          label: Text(destination.label),
                        ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: body),
                ],
              )
            : body,
      ),
      bottomNavigationBar:
          wide ||
              ![
                '/',
                '/places',
                '/bookings',
                '/requests',
                '/more',
              ].contains(path)
          ? null
          : NavigationBar(
              height: MediaQuery.textScalerOf(context).scale(11) > 16 ? 96 : 56,
              selectedIndex: selected < 0 ? 0 : selected,
              onDestinationSelected: (index) =>
                  context.go(destinations[index].path),
              destinations: [
                for (final destination in destinations)
                  NavigationDestination(
                    icon: OwnerDesignIcon(
                      destination.icon,
                      color: AppColors.muted,
                    ),
                    selectedIcon: OwnerDesignIcon(destination.icon),
                    label: destination.label,
                  ),
              ],
            ),
    );
  }
}

class WorkspaceHome extends ConsumerWidget {
  const WorkspaceHome({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(ownerContextProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        OwnerFeature(
          eyebrow: context.l10n.appTitle,
          title: context.l10n.welcome,
          body: context.l10n.welcomeBody,
        ),
        const SizedBox(height: 20),
        if (workspace.allows('places.view'))
          OwnerMenuRow(
            title: context.l10n.viewPlaces,
            onTap: () => context.go('/places'),
          ),
        const SizedBox(height: 12),
        if (workspace.allows('bookings.view'))
          OwnerMenuRow(
            title: context.l10n.viewBookings,
            onTap: () => context.go('/bookings'),
          ),
      ],
    );
  }
}

class WorkspaceBookings extends ConsumerWidget {
  const WorkspaceBookings({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(ownerContextProvider);
    if (workspace.place == null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                workspace.allows('places.view')
                    ? context.l10n.choosePlaceForBookings
                    : context.l10n.placeAccessRequired,
                textAlign: TextAlign.center,
              ),
              if (workspace.allows('places.view'))
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: OutlinedButton(
                    onPressed: () => choosePlace(context, ref),
                    child: Text(context.l10n.choosePlace),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return _BookingList(
      key: ValueKey('${workspace.revision}/${workspace.place!.id}'),
      organization: workspace.organization!.id,
      place: workspace.place!.id,
    );
  }
}

class _BookingList extends ConsumerStatefulWidget {
  const _BookingList({
    super.key,
    required this.organization,
    required this.place,
  });
  final int organization, place;
  @override
  ConsumerState<_BookingList> createState() => _BookingListState();
}

class _BookingListState extends ConsumerState<_BookingList> {
  late final PagedController<OwnerBooking> bookings;
  @override
  void initState() {
    super.initState();
    bookings = PagedController(
      loadPage: (query) => ref
          .read(ownerRepositoryProvider)
          .bookings(widget.organization, widget.place, query),
      idOf: (booking) => booking.id,
    );
    unawaited(bookings.refresh());
  }

  @override
  void dispose() {
    bookings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PagedList<OwnerBooking>(
    controller: bookings,
    emptyMessage: context.l10n.noBookings,
    itemBuilder: (context, booking) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: OwnerSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              bookingStatus(context, booking.status),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.brand,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${context.l10n.bookingReference}: ${booking.reference}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              booking.type == 'slot'
                  ? context.l10n.slotsOnly
                  : context.l10n.packagesOnly,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 6),
            if (booking.paymentStatus != null)
              Text(
                booking.paymentNeedsReview
                    ? context.l10n.bookingPaymentReview
                    : paymentLabel(context, booking.paymentStatus),
              ),
            if (booking.accessStatus != null)
              Text(accessLabel(context, booking.accessStatus)),
            if (booking.totalRiyal != null)
              Text(
                '${booking.totalRiyal} ${context.l10n.currencySar}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.brand,
                  fontWeight: FontWeight.w700,
                ),
              ),
            OutlinedButton(
              onPressed: () async {
                await context.push('/bookings/${booking.id}');
                if (mounted) await bookings.refresh();
              },
              child: Text(context.l10n.bookingDetailsTitle),
            ),
          ],
        ),
      ),
    ),
  );
}

String bookingStatus(BuildContext context, String status) => switch (status) {
  'pending' => context.l10n.statusPending,
  'confirmed' => context.l10n.statusConfirmed,
  'completed' => context.l10n.statusCompleted,
  'cancelled' => context.l10n.statusCancelled,
  'expired' => context.l10n.statusExpired,
  _ => context.l10n.statusUnavailable,
};

class WorkspaceAccount extends ConsumerWidget {
  const WorkspaceAccount({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(ownerContextProvider);
    final session = ref.watch(sessionProvider);
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          OwnerValue(
            label: context.l10n.signedInAs,
            value: session.user?.name ?? '',
          ),
          const SizedBox(height: 20),
          Text(
            context.l10n.manageOrganization,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          OwnerSurface(
            padding: EdgeInsets.zero,
            radius: 20,
            child: Column(
              children: [
                if (workspace.canCreateOrganization)
                  OwnerMenuRow(
                    title: context.l10n.newOrganization,
                    onTap: () => context.go('/organization/new'),
                  ),
                if (workspace.allows(
                  'organizations.manage',
                  organizationWide: true,
                ))
                  OwnerMenuRow(
                    title: context.l10n.organizationDetails,
                    onTap: () => context.go('/organization/edit'),
                  ),
                if (workspace.allows('billing.view', organizationWide: true))
                  OwnerMenuRow(
                    title: context.l10n.billingDetails,
                    onTap: () => context.go('/organization/billing'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            context.l10n.accountPreferences,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          OwnerSurface(
            padding: EdgeInsets.zero,
            radius: 20,
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(children: [Expanded(child: LanguageButton())]),
                ),
                OwnerMenuRow(
                  title: context.l10n.refreshAccess,
                  onTap: workspace.refreshAccess,
                ),
                const SignOutButton(),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            workspace.access?.scope == 'all'
                ? context.l10n.allPlaceAccess
                : context.l10n.specificPlaceAccess,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (session.error != null)
            Text(failureMessage(context, session.error)),
        ],
      ),
    );
  }
}

class InactiveAccountScreen extends ConsumerWidget {
  const InactiveAccountScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(
      title: Text(context.l10n.appTitle),
      actions: const [LanguageButton()],
    ),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.l10n.accountInactive, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: ref.read(sessionProvider).restore,
              child: Text(context.l10n.signIn),
            ),
          ],
        ),
      ),
    ),
  );
}
