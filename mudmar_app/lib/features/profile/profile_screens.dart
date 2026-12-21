import '../../core/design/shimmer.dart';
import '../discovery/domain/venue.dart';
import '../../l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/design/app_theme.dart';
import '../../core/design/design_asset.dart';
import '../auth/auth_controller.dart';
import '../auth/auth_sheet.dart';
import '../discovery/presentation/widgets/discovery_shell.dart';
import 'profile_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.section});
  final String? section;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    if (auth.isLoading) {
      return const DiscoveryShell(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24),
          child: SkeletonRows(count: 5, thumbnail: true),
        ),
      );
    }
    if (auth.value == null) {
      return DiscoveryShell(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.l10n.signInToAccessYourAccount),
              TextButton(
                onPressed: () =>
                    requireAuth(context, () => ref.invalidate(profileProvider)),
                child: Text(context.l10n.signIn),
              ),
              if (auth.hasError)
                TextButton(
                  onPressed: () => ref.invalidate(authProvider),
                  child: Text(context.l10n.tryAgain),
                ),
            ],
          ),
        ),
      );
    }
    final profile = ref.watch(profileProvider);
    return profile.when(
      loading: () => const DiscoveryShell(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24),
          child: SkeletonRows(count: 5, thumbnail: true),
        ),
      ),
      error: (error, _) => DiscoveryShell(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$error'),
              TextButton(
                onPressed: () => ref.invalidate(profileProvider),
                child: Text(context.l10n.tryAgain),
              ),
            ],
          ),
        ),
      ),
      data: (data) {
        if (data['user'] is! Map) return const SizedBox.shrink();
        final user = data['user'] as Map<String, dynamic>;
        return switch (section) {
          'personal' => _ProfileForm(user: user),
          'security' => const _PasswordForm(),
          'notifications' => _NotificationForm(user: user),
          'language' => const _LanguageScreen(),
          _ => _Overview(data: data),
        };
      },
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.navigation = false,
    this.heading,
  });
  final Widget? heading;
  final String title, subtitle;
  final List<Widget> children;
  final bool navigation;
  @override
  Widget build(BuildContext context) => DiscoveryShell(
    navigation: navigation,
    child: Column(
      children: [
        heading ?? PageHeading(title, subtitle: subtitle, bottomPadding: 14),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            children: children,
          ),
        ),
      ],
    ),
  );
}

class _Overview extends ConsumerStatefulWidget {
  const _Overview({required this.data});
  final Map<String, dynamic> data;
  @override
  ConsumerState<_Overview> createState() => _OverviewState();
}

class _OverviewState extends ConsumerState<_Overview> {
  bool busy = false;
  String? error;
  @override
  Widget build(BuildContext context) {
    final user = widget.data['user'] as Map<String, dynamic>;
    final name = user['name'] as String;
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map(
          (p) => (p.startsWith('ال') && p.length > 2 ? p.substring(2) : p)
              .characters
              .first,
        )
        .join(' ');
    return ProfilePage(
      title: context.l10n.myAccount,
      subtitle: context.l10n.everythingForYourSportingJourney,
      navigation: true,
      children: [
        Material(
          color: AppColors.brand,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => context.push('/profile/personal'),
            child: Container(
              constraints: const BoxConstraints(minHeight: 136),
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: SizedBox(
                      width: 60,
                      height: 60,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const DesignAsset('profile_imgEllipse', size: 60),
                          Text(
                            initials,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: AppColors.brand,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 23,
                            height: 1.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user['phone'] as String? ??
                              user['email'] as String? ??
                              '',
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.start,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xBFFFFFFF),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          context.l10n.editProfile,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.lime,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _Shortcut(
                context.l10n.favourites,
                context.l10n.savedPlaces(
                  formatNumber(
                    widget.data['favorites_count'] as num? ?? 0,
                    context.l10n.localeName,
                  ),
                  (widget.data['favorites_count'] as num? ?? 0),
                ),
                'Heart',
                () async {
                  await context.push('/profile/favorites');
                  ref.invalidate(profileProvider);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Shortcut(
                context.l10n.myBookings,
                context.l10n.bookings(
                  formatNumber(
                    widget.data['bookings_count'] as num? ?? 0,
                    context.l10n.localeName,
                  ),
                  (widget.data['bookings_count'] as num? ?? 0),
                ),
                'Dumbbell',
                () => context.push('/profile/bookings'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          context.l10n.settings,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        for (final item in [
          (
            context.l10n.notifications,
            context.l10n.emailAndInApp,
            'Bell',
            'notifications',
          ),
          (
            context.l10n.language,
            ref.watch(localeProvider).languageCode == 'en'
                ? 'English'
                : 'العربية',
            'Globe',
            'language',
          ),
          (
            context.l10n.security,
            context.l10n.changePassword,
            'ShieldCheck',
            'security',
          ),
        ]) ...[
          ProfileRow(
            title: item.$1,
            detail: item.$2,
            icon: item.$3,
            onTap: () => context.push('/profile/${item.$4}'),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 6),
        ProfileRow(
          title: busy ? context.l10n.signingOut : context.l10n.signOut,
          detail: context.l10n.signOutOfYourAccountOnThis,
          icon: 'LogOut',
          onTap: busy
              ? null
              : () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: Text(dialogContext.l10n.signOut),
                      content: Text(dialogContext.l10n.signOutConfirmation),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext, false),
                          child: Text(dialogContext.l10n.cancel),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext, true),
                          child: Text(dialogContext.l10n.signOut),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true || !mounted) return;
                  setState(() {
                    busy = true;
                    error = null;
                  });
                  try {
                    await ref.read(authProvider.notifier).logout();
                    if (context.mounted) context.go('/');
                  } catch (_) {
                    if (mounted) {
                      setState(() {
                        busy = false;
                        error = context.l10n.unableToSignOutPleaseTryAgain2;
                      });
                    }
                  }
                },
        ),
        if (error != null) _Error(error!),
      ],
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(this.title, this.detail, this.icon, this.onTap);
  final String title, detail, icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: AppColors.line),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        constraints: const BoxConstraints(minHeight: 82),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DesignAsset('profile_imgIcon$icon', size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brand,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              detail,
              style: const TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ],
        ),
      ),
    ),
  );
}

class ProfileRow extends StatelessWidget {
  const ProfileRow({
    super.key,
    required this.title,
    required this.detail,
    required this.icon,
    this.onTap,
    this.trailing,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
    this.trailingSpacing = 8,
  });
  final String title, detail, icon;
  final EdgeInsetsGeometry padding;
  final double trailingSpacing;
  final VoidCallback? onTap;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: AppColors.line),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: padding,
        child: Row(
          children: [
            DesignAsset('profile_imgIcon$icon', size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: trailingSpacing),
            trailing ??
                const DesignAsset('profile_imgIconChevronLeft', size: 14),
          ],
        ),
      ),
    ),
  );
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.user});
  final Map<String, dynamic> user;
  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final form = GlobalKey<FormState>();
  late final TextEditingController first, last, phone;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    final parts = (widget.user['name'] as String).trim().split(RegExp(r'\s+'));
    first = TextEditingController(text: parts.first);
    last = TextEditingController(text: parts.skip(1).join(' '));
    phone = TextEditingController(text: widget.user['phone'] as String? ?? '');
  }

  @override
  void dispose() {
    first.dispose();
    last.dispose();
    phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProfilePage(
    title: context.l10n.personalInformation,
    subtitle: context.l10n.keepYourDetailsUpToDate,
    children: [
      Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Field(
                    context.l10n.firstName,
                    first,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? context.l10n.enterYourFirstName
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: _Field(context.l10n.lastName, last)),
              ],
            ),
            _Field(
              context.l10n.mobileNumber,
              phone,
              hint: '+966 5X XXX XXXX',
              keyboard: TextInputType.phone,
              validator: (v) =>
                  v != null &&
                      v.trim().isNotEmpty &&
                      !RegExp(r'^(?:0?|\+966)5[0-9]{8}$').hasMatch(v.trim())
                  ? context.l10n.enterANumberInTheFormatXxxxxxxx
                  : null,
            ),
            ProfileRow(
              title: context.l10n.emailAddress,
              detail:
                  '${widget.user['email'] ?? '—'}${widget.user['email_verified_at'] != null ? context.l10n.verifiedSuffix : ''}',
              icon: 'EmailShield',
              trailing: const SizedBox.shrink(),
            ),
            if (error != null) _Error(error!),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (!form.currentState!.validate()) return;
                      setState(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        final name = '${first.text.trim()} ${last.text.trim()}'
                            .trim();
                        await ref
                            .read(profileApiProvider)
                            .request(
                              'profile',
                              method: 'PATCH',
                              body: {
                                'name': name,
                                'phone': phone.text.trim().isEmpty
                                    ? null
                                    : phone.text.trim(),
                              },
                            );
                        ref.read(authProvider.notifier).updateIdentity(name);
                        ref.invalidate(profileProvider);
                        if (context.mounted) {
                          context.pop();
                          _saved(context);
                        }
                      } catch (e) {
                        if (mounted) {
                          setState(() {
                            busy = false;
                            error = '$e';
                          });
                        }
                      }
                    },
              child: Text(
                busy ? context.l10n.saving : context.l10n.saveChanges,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _PasswordForm extends ConsumerStatefulWidget {
  const _PasswordForm();
  @override
  ConsumerState<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends ConsumerState<_PasswordForm> {
  final form = GlobalKey<FormState>();
  final current = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    current.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProfilePage(
    title: context.l10n.security,
    subtitle: context.l10n.aNewPasswordForYourAccount,
    children: [
      Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            _Notice(
              context.l10n.chooseAStrongPassword,
              context.l10n.afterChangingYourPasswordSignInAgain,
            ),
            _Field(
              context.l10n.currentPassword,
              current,
              secret: true,
              validator: (v) => v == null || v.isEmpty
                  ? context.l10n.enterYourCurrentPassword
                  : null,
            ),
            _Field(
              context.l10n.newPassword,
              password,
              secret: true,
              hint: context.l10n.charactersWithUppercaseAndLowercaseLettersAnd,
              validator: (v) =>
                  v == null ||
                      v.length < 8 ||
                      !RegExp(r'[a-z]').hasMatch(v) ||
                      !RegExp(r'[A-Z]').hasMatch(v) ||
                      !RegExp(r'[0-9]').hasMatch(v)
                  ? context.l10n.useCharactersWithUppercaseAndLowercaseLetters
                  : null,
            ),
            _Field(
              context.l10n.confirmPassword,
              confirm,
              secret: true,
              hint: context.l10n.reEnterTheNewPassword,
              validator: (v) =>
                  v != password.text ? context.l10n.passwordsDoNotMatch : null,
            ),
            if (error != null) _Error(error!),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (!form.currentState!.validate()) return;
                      setState(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        await ref
                            .read(profileApiProvider)
                            .request(
                              'profile/password',
                              method: 'PUT',
                              body: {
                                'current_password': current.text,
                                'password': password.text,
                                'password_confirmation': confirm.text,
                              },
                            );
                        await ref.read(authProvider.notifier).clearSession();
                        if (context.mounted) {
                          context.go('/profile');
                          _saved(
                            context,
                            context.l10n.passwordChangedPleaseSignInAgain,
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          setState(() {
                            busy = false;
                            error = '$e';
                          });
                        }
                      }
                    },
              child: Text(
                busy ? context.l10n.saving : context.l10n.savePassword,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _NotificationForm extends ConsumerStatefulWidget {
  const _NotificationForm({required this.user});
  final Map<String, dynamic> user;
  @override
  ConsumerState<_NotificationForm> createState() => _NotificationFormState();
}

class _NotificationFormState extends ConsumerState<_NotificationForm> {
  late bool email = widget.user['email_notifications'] as bool? ?? true;
  late bool app = widget.user['app_notifications'] as bool? ?? true;
  bool busy = false;
  String? error;
  Widget toggle(
    String title,
    String detail,
    bool value,
    ValueChanged<bool> change,
  ) => Container(
    constraints: const BoxConstraints(minHeight: 82),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                detail,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
        Semantics(
          label: title,
          toggled: value,
          button: true,
          child: InkWell(
            onTap: busy ? null : () => change(!value),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: DesignAsset(
                  value ? 'profile_toggleOn' : 'profile_toggleOff',
                  width: 44,
                  height: 26,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: context.l10n.notifications,
    subtitle: context.l10n.chooseHowYouReceiveUpdates,
    children: [
      toggle(
        context.l10n.emailAddress,
        context.l10n.ordersAndMemberships,
        email,
        (v) => setState(() => email = v),
      ),
      const SizedBox(height: 14),
      toggle(
        context.l10n.inApp,
        context.l10n.updatesAboutYourAccount,
        app,
        (v) => setState(() => app = v),
      ),
      const SizedBox(height: 14),
      _Notice(
        context.l10n.youReInControl,
        context.l10n.youCanChangeThesePreferencesAtAny,
      ),
      const SizedBox(height: 14),
      if (error != null) _Error(error!),
      FilledButton(
        onPressed: busy
            ? null
            : () async {
                setState(() {
                  busy = true;
                  error = null;
                });
                try {
                  await ref
                      .read(profileApiProvider)
                      .request(
                        'profile/preferences',
                        method: 'PUT',
                        body: {
                          'email_notifications': email,
                          'app_notifications': app,
                        },
                      );
                  ref.invalidate(profileProvider);
                  if (context.mounted) {
                    context.pop();
                    _saved(context);
                  }
                } catch (e) {
                  if (mounted) {
                    setState(() {
                      busy = false;
                      error = '$e';
                    });
                  }
                }
              },
        child: Text(busy ? context.l10n.saving : context.l10n.savePreferences),
      ),
    ],
  );
}

class _LanguageScreen extends ConsumerStatefulWidget {
  const _LanguageScreen();
  @override
  ConsumerState<_LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends ConsumerState<_LanguageScreen> {
  String? _selection;
  bool _saving = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(localeProvider).languageCode;
    final selected = _selection ?? current;
    Widget languageRow(String code, String title, String description) =>
        Semantics(
          selected: selected == code,
          child: ProfileRow(
            title: title,
            detail: current == code
                ? context.l10n.currentLanguage
                : description,
            icon: selected == code ? 'Check' : 'LanguageGlobe',
            padding: const EdgeInsetsDirectional.fromSTEB(18, 11, 14, 11),
            trailingSpacing: 16,
            onTap: _saving ? null : () => setState(() => _selection = code),
          ),
        );
    return ProfilePage(
      title: context.l10n.appLanguage,
      subtitle: context.l10n.chooseYourPreferredLanguage,
      heading: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 16, 24, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconButton(
              tooltip: context.l10n.back,
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/profile'),
              icon: const DesignAsset('4_43_imgIconArrowRight'),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.appLanguage,
                      style: const TextStyle(
                        fontSize: 22,
                        height: 34 / 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.l10n.chooseYourPreferredLanguage,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      children: [
        languageRow('ar', 'العربية', context.l10n.arabicLanguageName),
        const SizedBox(height: 14),
        languageRow('en', 'English', context.l10n.englishLanguageName),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        const SizedBox(height: 14),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(double.infinity, 54),
          ),
          onPressed: _saving
              ? null
              : () async {
                  setState(() {
                    _saving = true;
                    _error = null;
                  });
                  try {
                    await ref
                        .read(localeProvider.notifier)
                        .setLanguage(selected);
                    if (!context.mounted) return;
                    context.pop();
                  } catch (_) {
                    if (mounted) {
                      setState(() {
                        _saving = false;
                        _error = context.l10n.unableToSaveChanges;
                      });
                    }
                  }
                },
          child: Text(
            _saving ? context.l10n.saving : context.l10n.saveLanguage,
          ),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field(
    this.label,
    this.controller, {
    this.hint,
    this.secret = false,
    this.keyboard,
    this.validator,
  });
  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool secret;
  final TextInputType? keyboard;
  final FormFieldValidator<String>? validator;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 71),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        Semantics(
          label: label,
          child: TextFormField(
            controller: controller,
            textDirection: keyboard == TextInputType.phone
                ? TextDirection.ltr
                : null,
            textAlign: TextAlign.start,
            obscureText: secret,
            enableSuggestions: !secret,
            autocorrect: !secret,
            keyboardType: keyboard,
            textInputAction: TextInputAction.next,
            validator: validator,
            style: const TextStyle(fontSize: 15),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.zero,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              hintText: hint,
              hintStyle: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice(this.title, this.detail);
  final String title, detail;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.soft,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.brand,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          detail,
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
      ],
    ),
  );
}

class _Error extends StatelessWidget {
  const _Error(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Semantics(
      liveRegion: true,
      child: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    ),
  );
}

void _saved(BuildContext context, [String? text]) => ScaffoldMessenger.of(
  context,
).showSnackBar(SnackBar(content: Text(text ?? context.l10n.changesSaved)));
