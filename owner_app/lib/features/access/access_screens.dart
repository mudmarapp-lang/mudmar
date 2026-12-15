import 'dart:async';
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
      appBar: AppBar(
        title: Text(context.l10n.chooseOrganization),
        actions: const [LanguageButton(), SignOutButton()],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                maxLength: 100,
                decoration: InputDecoration(labelText: context.l10n.search),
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
                itemBuilder: (context, organization) => ListTile(
                  title: Text(organization.name),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => workspace.selectOrganization(organization),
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
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.appTitle),
        actions: const [LanguageButton(), SignOutButton()],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: session,
          builder: (context, _) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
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
                      ),
                      const SizedBox(height: 20),
                      if (empty && workspace.canCreateOrganization)
                        TextButton(
                          onPressed: () => context.go('/organization/new'),
                          child: Text(context.l10n.newOrganization),
                        ),
                      FilledButton(
                        onPressed: () => workspace.organization == null
                            ? workspace.bootstrap()
                            : workspace.refreshAccess(),
                        child: Text(context.l10n.retry),
                      ),
                      const SizedBox(height: 8),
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
    final destinations = <({String path, String label, IconData icon})>[
      (path: '/', label: context.l10n.home, icon: Icons.home_outlined),
      if (workspace.allows('places.view'))
        (
          path: '/places',
          label: context.l10n.places,
          icon: Icons.place_outlined,
        ),
      if (workspace.allows('bookings.view'))
        (
          path: '/bookings',
          label: context.l10n.bookings,
          icon: Icons.calendar_month_outlined,
        ),
      (path: '/more', label: context.l10n.more, icon: Icons.more_horiz),
    ];
    final selected = destinations.indexWhere(
      (destination) =>
          destination.path == path ||
          destination.path == '/places' && path.startsWith('/places/') ||
          destination.path == '/more' && path.startsWith('/organization/'),
    );
    final wide = MediaQuery.sizeOf(context).width >= 760;
    final body = Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                key: const Key('organization-switch'),
                onPressed: () async {
                  if (await ref.read(editGuardProvider).leave(context)) {
                    workspace.chooseOrganization();
                  }
                },
                icon: const Icon(Icons.business_outlined),
                label: Text(
                  workspace.organization?.name ?? context.l10n.organizations,
                ),
              ),
              if (workspace.allows('places.view'))
                TextButton.icon(
                  key: const Key('place-switch'),
                  onPressed: () => choosePlace(context, ref),
                  icon: const Icon(Icons.place_outlined),
                  label: Text(workspace.place?.name ?? context.l10n.allPlaces),
                ),
              if (workspace.place != null)
                TextButton(
                  onPressed: () async {
                    if (await ref.read(editGuardProvider).leave(context)) {
                      workspace.selectPlace(null);
                    }
                  },
                  child: Text(context.l10n.allPlaces),
                ),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.appTitle),
        actions: [
          IconButton(
            tooltip: context.l10n.refreshAccess,
            onPressed: () async {
              if (await ref.read(editGuardProvider).leave(context)) {
                workspace.refreshAccess();
              }
            },
            icon: const Icon(Icons.refresh),
          ),
          const LanguageButton(),
        ],
      ),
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
                          icon: Icon(destination.icon),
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
          wide || !['/', '/places', '/bookings', '/more'].contains(path)
          ? null
          : NavigationBar(
              selectedIndex: selected < 0 ? 0 : selected,
              onDestinationSelected: (index) =>
                  context.go(destinations[index].path),
              destinations: [
                for (final destination in destinations)
                  NavigationDestination(
                    icon: Icon(destination.icon),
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
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          context.l10n.yourWork,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(context.l10n.yourWorkBody),
        const SizedBox(height: 24),
        if (workspace.allows('places.view'))
          Card(
            child: ListTile(
              leading: const Icon(Icons.place_outlined),
              title: Text(context.l10n.viewPlaces),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/places'),
            ),
          ),
        if (workspace.allows('bookings.view'))
          Card(
            child: ListTile(
              leading: const Icon(Icons.calendar_month_outlined),
              title: Text(context.l10n.viewBookings),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/bookings'),
            ),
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
    itemBuilder: (context, booking) => ListTile(
      title: Text('${context.l10n.bookingReference}: ${booking.reference}'),
      subtitle: Text(bookingStatus(context, booking.status)),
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
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            context.l10n.account,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          Text(session.user?.name ?? ''),
          Text(session.user?.email ?? ''),
          const SizedBox(height: 16),
          Text(
            workspace.access?.scope == 'all'
                ? context.l10n.allPlaceAccess
                : context.l10n.specificPlaceAccess,
          ),
          const SizedBox(height: 16),
          if (workspace.canCreateOrganization)
            ListTile(
              title: Text(context.l10n.newOrganization),
              onTap: () => context.go('/organization/new'),
            ),
          if (workspace.allows('organizations.manage', organizationWide: true))
            ListTile(
              title: Text(context.l10n.organizationDetails),
              onTap: () => context.go('/organization/edit'),
            ),
          if (workspace.allows('billing.view', organizationWide: true))
            ListTile(
              title: Text(context.l10n.billingDetails),
              onTap: () => context.go('/organization/billing'),
            ),
          const SignOutButton(),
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
