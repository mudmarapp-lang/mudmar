import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/design/app_theme.dart';
import '../features/operations/operations_screens.dart';
import '../core/design/owner_widgets.dart';
import '../core/network/api_client.dart';
import '../core/widgets/feedback.dart';
import '../features/auth/session_controller.dart';
import '../l10n/localization.dart';
import 'providers.dart';
import 'owner_notifications.dart';
import 'owner_controls.dart';
import '../features/access/access_screens.dart';
import '../features/access/owner_context.dart';
import '../features/places/place_screens.dart';
import '../features/places/place_content_screens.dart';
import '../features/places/photo_screen.dart';
import '../features/places/organization_screen.dart';
import '../features/places/place_widgets.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(sessionProvider);
  final workspace = ref.watch(ownerContextProvider);
  var returnPath = '/';
  const destinations = {
    '/',
    '/places',
    '/bookings',
    '/more',
    '/requests',
    '/manual-booking',
    '/check-in',
    '/organization/new',
    '/organization/edit',
    '/organization/billing',
  };
  bool isDestination(String path) =>
      destinations.contains(path) ||
      RegExp(
        r'^/places/[1-9]\d*(?:/(?:edit|location|amenities|hours|photos|preview|status))?$',
      ).hasMatch(path) ||
      path == '/places/new' ||
      RegExp(
        r'^/(?:bookings/[1-9]\d*(?:/(?:payments|history))?|requests/[1-9]\d*)$',
      ).hasMatch(path);
  bool permitted(String path) {
    if (path.startsWith('/places')) {
      if (!workspace.allows('places.view')) return false;
      if (path == '/places/new') {
        return workspace.allows('places.manage', organizationWide: true);
      }
      if (RegExp(r'/(?:edit|location|status)$').hasMatch(path)) {
        return workspace.allows('places.manage');
      }
      return true;
    }
    if (path == '/organization/new') {
      return workspace.canCreateOrganization;
    }
    if (path == '/organization/edit') {
      return workspace.allows('organizations.manage', organizationWide: true);
    }
    if (path == '/organization/billing') {
      return workspace.allows('billing.view', organizationWide: true);
    }
    return path != '/bookings' || workspace.allows('bookings.view');
  }

  Future<bool> exitEditor(BuildContext context, GoRouterState state) async =>
      workspace.status != OwnerContextStatus.ready ||
      await ref.read(editGuardProvider).leave(context);
  final router = GoRouter(
    initialLocation: '/startup',
    refreshListenable: Listenable.merge([session, workspace]),
    redirect: (context, state) {
      final path = state.uri.path;
      String? target;
      if (session.status == SessionStatus.restoring ||
          session.status == SessionStatus.failed) {
        target = '/startup';
      } else if (session.status == SessionStatus.signedOut) {
        returnPath = '/';
        target =
            session.error is ApiFailure &&
                (session.error as ApiFailure).statusCode == 403
            ? '/account-inactive'
            : '/sign-in';
      } else {
        switch (workspace.status) {
          case OwnerContextStatus.loading:
            if (isDestination(path)) returnPath = path;
            target = '/access-loading';
          case OwnerContextStatus.choosing:
            target = '/organizations';
          case OwnerContextStatus.empty:
            target =
                path == '/organization/new' && workspace.canCreateOrganization
                ? path
                : '/no-access';
          case OwnerContextStatus.denied:
            target = '/access-denied';
          case OwnerContextStatus.failed:
            target = '/access-error';
          case OwnerContextStatus.ready:
            final requested = isDestination(path) ? path : returnPath;
            final allowed = permitted(requested);
            if (path == '/access-denied') return null;
            if (allowed) returnPath = requested;
            target = allowed ? requested : '/access-denied';
        }
      }
      return path == target ? null : target;
    },
    routes: [
      GoRoute(path: '/startup', builder: (_, _) => const _StartupScreen()),
      GoRoute(path: '/sign-in', builder: (_, _) => const _SignInScreen()),
      GoRoute(
        path: '/account-inactive',
        builder: (_, _) => const InactiveAccountScreen(),
      ),
      GoRoute(
        path: '/organizations',
        builder: (_, _) => const OrganizationScreen(),
      ),
      for (final path in [
        '/access-loading',
        '/no-access',
        '/access-denied',
        '/access-error',
      ])
        GoRoute(
          path: path,
          builder: (_, _) => AccessStatusScreen(path: path),
        ),
      ShellRoute(
        builder: (_, state, child) => OwnerShell(
          key: ValueKey('${session.revision}/${workspace.revision}'),
          path: state.uri.path,
          child: child,
        ),
        routes: [
          GoRoute(path: '/', builder: (_, _) => const OwnerDashboard()),
          GoRoute(
            path: '/requests',
            builder: (_, _) => const RequestListScreen(),
          ),
          GoRoute(
            path: '/requests/:id',
            builder: (_, state) =>
                RequestDetailScreen(id: int.parse(state.pathParameters['id']!)),
          ),
          GoRoute(
            path: '/manual-booking',
            builder: (_, _) => const ManualBookingScreen(),
          ),
          GoRoute(
            path: '/check-in',
            builder: (_, state) {
              final info = state.extra is Map ? state.extra! as Map : const {};
              return CheckInScreen(
                placeId:
                    (info['place_id'] as int?) ??
                    int.tryParse(state.uri.queryParameters['place_id'] ?? ''),
                code:
                    (info['code'] as String?) ??
                    state.uri.queryParameters['code'],
              );
            },
          ),
          GoRoute(
            path: '/bookings/:id',
            builder: (_, state) => OperationalBookingScreen(
              id: int.parse(state.pathParameters['id']!),
            ),
          ),
          GoRoute(
            path: '/bookings/:id/:collection',
            builder: (_, state) => BookingRecordsScreen(
              id: int.parse(state.pathParameters['id']!),
              collection: state.pathParameters['collection']!,
            ),
          ),
          GoRoute(
            path: '/places',
            builder: (_, _) => const PlacesScreen(),
            routes: [
              GoRoute(
                path: 'new',
                onExit: exitEditor,
                builder: (_, _) => const PlaceEditorScreen(),
              ),
              GoRoute(
                path: ':placeId',
                builder: (_, state) => PlaceDetailsScreen(
                  placeId: int.parse(state.pathParameters['placeId']!),
                ),
                routes: [
                  for (final section in [
                    'edit',
                    'location',
                    'amenities',
                    'hours',
                    'photos',
                    'preview',
                    'status',
                  ])
                    GoRoute(
                      path: section,
                      onExit: exitEditor,
                      builder: (_, state) {
                        final id = int.parse(state.pathParameters['placeId']!);
                        if (section == 'preview') {
                          return PlaceDetailsScreen(placeId: id, preview: true);
                        }
                        return PlaceLoader(
                          placeId: id,
                          builder: (place, reload) => switch (section) {
                            'edit' => PlaceEditorScreen(
                              key: ValueKey(place.version),
                              place: place,
                              onReload: reload,
                            ),
                            'location' => LocationEditorScreen(
                              key: ValueKey(place.version),
                              place: place,
                            ),
                            'amenities' => AmenitiesScreen(
                              key: ValueKey(place.version),
                              place: place,
                              preview:
                                  state.uri.queryParameters['preview'] ==
                                  'true',
                            ),
                            'hours' => HoursScreen(
                              place: place,
                              preview:
                                  state.uri.queryParameters['preview'] ==
                                  'true',
                            ),
                            'photos' => PhotosScreen(
                              place: place,
                              preview:
                                  state.uri.queryParameters['preview'] ==
                                  'true',
                            ),
                            _ => PublicationScreen(
                              key: ValueKey(place.version),
                              place: place,
                            ),
                          },
                        );
                      },
                    ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: '/organization/new',
            onExit: exitEditor,
            builder: (_, _) => const OrganizationScreenEditor(create: true),
          ),
          GoRoute(
            path: '/organization/edit',
            onExit: exitEditor,
            builder: (_, _) => const OrganizationScreenEditor(),
          ),
          GoRoute(
            path: '/organization/billing',
            onExit: exitEditor,
            builder: (_, _) => const OrganizationScreenEditor(billing: true),
          ),
          GoRoute(
            path: '/bookings',
            builder: (_, _) => const WorkspaceBookings(),
          ),
          GoRoute(path: '/more', builder: (_, _) => const WorkspaceAccount()),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class OwnerApp extends ConsumerStatefulWidget {
  const OwnerApp({super.key});
  @override
  ConsumerState<OwnerApp> createState() => _OwnerAppState();
}

class _OwnerAppState extends ConsumerState<OwnerApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.read(ownerNotificationsProvider);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(ownerContextProvider).resume();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    scaffoldMessengerKey: ownerMessenger,
    debugShowCheckedModeBanner: false,
    onGenerateTitle: (context) => context.l10n.appTitle,
    theme: AppTheme.light,
    locale: ref.watch(localeProvider),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    routerConfig: ref.watch(routerProvider),
  );
}

class _StartupScreen extends ConsumerWidget {
  const _StartupScreen();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.appTitle),
        actions: const [LanguageButton()],
      ),
      body: ListenableBuilder(
        listenable: session,
        builder: (context, _) => StatusView(
          message: session.status == SessionStatus.failed
              ? failureMessage(context, session.error)
              : context.l10n.sessionCheck,
          loading: session.status == SessionStatus.restoring,
          onRetry: session.status == SessionStatus.failed
              ? session.restore
              : null,
        ),
      ),
    );
  }
}

class _SignInScreen extends ConsumerStatefulWidget {
  const _SignInScreen();
  @override
  ConsumerState<_SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<_SignInScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  bool obscure = true;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await ref.read(sessionProvider).signIn(email.text, password.text);
    if (mounted) password.clear();
  }

  void help() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.l10n.signInHelp),
      content: Text(context.l10n.signInHelpBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.continueLabel),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: session,
          builder: (context, _) => Column(
            children: [
              OwnerHeader(
                title: context.l10n.ownerSignIn,
                subtitle: context.l10n.welcomeBack,
                actions: const [LanguageButton()],
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Form(
                        key: form,
                        child: AutofillGroup(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              OwnerFeature(
                                eyebrow: context.l10n.appTitle,
                                title: context.l10n.businessCloser,
                                body: context.l10n.businessWelcome,
                              ),
                              const SizedBox(height: 18),
                              OwnerFieldLabel(
                                label: context.l10n.email,
                                child: TextFormField(
                                  controller: email,
                                  enabled: !session.busy,
                                  maxLength: 255,
                                  keyboardType: TextInputType.emailAddress,
                                  textDirection: TextDirection.ltr,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.username],
                                  decoration: InputDecoration(
                                    hintText: context.l10n.emailHint,
                                    counterText: '',
                                  ),
                                  validator: (value) =>
                                      FormValidation.email(context, value),
                                ),
                              ),
                              const SizedBox(height: 28),
                              OwnerFieldLabel(
                                label: context.l10n.password,
                                child: TextFormField(
                                  controller: password,
                                  enabled: !session.busy,
                                  obscureText: obscure,
                                  maxLength: 255,
                                  enableSuggestions: false,
                                  autocorrect: false,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [AutofillHints.password],
                                  onFieldSubmitted: (_) {
                                    if (!session.busy) submit();
                                  },
                                  decoration: InputDecoration(
                                    hintText: context.l10n.passwordHint,
                                    counterText: '',
                                    suffixIcon: IconButton(
                                      tooltip: obscure
                                          ? context.l10n.showPassword
                                          : context.l10n.hidePassword,
                                      onPressed: () =>
                                          setState(() => obscure = !obscure),
                                      icon: Icon(
                                        obscure
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                  validator: (value) =>
                                      FormValidation.required(context, value),
                                ),
                              ),
                              if (session.error != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 16),
                                  child: Text(
                                    session.error is ApiFailure &&
                                            (session.error as ApiFailure)
                                                    .kind ==
                                                ApiFailureKind.validation
                                        ? context.l10n.invalidCredentials
                                        : failureMessage(
                                            context,
                                            session.error,
                                          ),
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.error,
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 18),
                              TextButton(
                                onPressed: help,
                                child: Text(context.l10n.forgotPassword),
                              ),
                              const SizedBox(height: 12),
                              TextButton(
                                onPressed: help,
                                child: Text(context.l10n.signInHelp),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              OwnerActionDock(
                child: FilledButton(
                  onPressed: session.busy ? null : submit,
                  child: session.busy
                      ? SizedBox.square(
                          dimension: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            semanticsLabel: context.l10n.loading,
                          ),
                        )
                      : Text(context.l10n.signIn),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
