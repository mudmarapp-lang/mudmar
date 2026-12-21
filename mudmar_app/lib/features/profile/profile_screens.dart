import 'dart:async';
import 'package:url_launcher/url_launcher.dart';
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

String _displayPhone(String phone) {
  final match = RegExp(
    r'^(?:\+966|966|0)?(5[0-9]{8})$',
  ).firstMatch(phone.trim());
  return match == null ? phone : '0${match.group(1)}';
}

final profileSettingsRoutes = [
  for (final section in ['personal', 'security', 'notifications', 'language'])
    GoRoute(
      path: section,
      pageBuilder: (_, state) =>
          _SettingsPage(key: state.pageKey, section: section),
    ),
];

class _SettingsPage extends Page<void> {
  const _SettingsPage({required super.key, required this.section});
  final String section;

  @override
  Route<void> createRoute(BuildContext context) => _settingsSheet<void>(
    context,
    settings: this,
    child: ProfileScreen(section: section),
  );
}

Route<T> _settingsSheet<T>(
  BuildContext context, {
  RouteSettings? settings,
  required Widget child,
}) => ModalBottomSheetRoute<T>(
  settings: settings,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: AppColors.paper,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: child,
      ),
    ),
  ),
);

class _SignOutConfirmation extends StatelessWidget {
  const _SignOutConfirmation();

  @override
  Widget build(BuildContext context) => _SettingsContent(
    title: context.l10n.signOut,
    subtitle: context.l10n.signOutConfirmation,
    children: [
      FilledButton(
        onPressed: () => Navigator.pop(context, true),
        child: Text(context.l10n.signOut),
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: Text(context.l10n.cancel),
      ),
    ],
  );
}

class _SettingsContent extends StatelessWidget {
  const _SettingsContent({
    required this.title,
    required this.subtitle,
    required this.children,
  });
  final String title, subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
          ),
          IconButton.filledTonal(
            style: IconButton.styleFrom(
              backgroundColor: AppColors.soft,
              foregroundColor: AppColors.brand,
            ),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => context.pop(),
            icon: const DesignAsset('review_close'),
          ),
        ],
      ),
      Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 20),
      ...children,
    ],
  );
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.section});
  final String? section;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inSheet = section != null;
    Widget status(Widget child) =>
        inSheet ? child : DiscoveryShell(child: Center(child: child));
    final auth = ref.watch(authProvider);
    if (auth.isLoading) return _ProfileLoading(section: section);
    if (auth.value == null) {
      return status(
        Column(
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
      );
    }
    final profile = ref.watch(profileProvider);
    return profile.when(
      loading: () => _ProfileLoading(section: section),
      error: (error, _) => status(
        Column(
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
  });
  final String title, subtitle;
  final List<Widget> children;
  final bool navigation;
  @override
  Widget build(BuildContext context) => DiscoveryShell(
    navigation: navigation,
    child: Column(
      children: [
        PageHeading(title, subtitle: subtitle, bottomPadding: 14),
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

class _ProfileLoading extends StatelessWidget {
  const _ProfileLoading({required this.section});
  final String? section;

  @override
  Widget build(BuildContext context) {
    if (section != null) return const SkeletonRows(count: 2);
    return ProfilePage(
      title: context.l10n.myAccount,
      subtitle: context.l10n.everythingForYourSportingJourney,
      navigation: true,
      children: const [
        Shimmer(
          overlay: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AccountPlaceholder(),
              SizedBox(height: 14),
              Row(
                spacing: 10,
                children: [
                  Expanded(child: _ShortcutPlaceholder(_Shortcut.mint)),
                  Expanded(child: _ShortcutPlaceholder(_Shortcut.lime)),
                ],
              ),
              SizedBox(height: 19),
              SkeletonBlock(16, width: 88),
              SizedBox(height: 19),
              _SettingPlaceholder(.46),
              SizedBox(height: 8),
              _SettingPlaceholder(.3),
              SizedBox(height: 8),
              _SettingPlaceholder(.4),
              SizedBox(height: 14),
              _SettingPlaceholder(.52),
            ],
          ),
        ),
      ],
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.avatar,
    required this.details,
    this.onEdit,
  });

  final Widget avatar;
  final Widget details;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.bottomEnd,
          end: AlignmentDirectional.topStart,
          colors: [Color(0xFF0B4035), Color(0xFF176550)],
        ),
      ),
      child: CustomPaint(
        painter: _ProfileTrack(Directionality.of(context)),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onEdit,
            child: Container(
              constraints: const BoxConstraints(minHeight: 122),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                spacing: 14,
                children: [
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      color: Color(0x26FFFFFF),
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: avatar,
                    ),
                  ),
                  Expanded(child: details),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ProfileTrack extends CustomPainter {
  const _ProfileTrack(this.direction);
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (direction == TextDirection.ltr) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final lane = Paint()
      ..color = AppColors.lime.withValues(alpha: .07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    // Keep the bend on the trailing side, clear of the avatar.
    canvas.translate(-12, size.height * .67);
    canvas.rotate(.48);
    for (var i = 0; i < 7; i++) {
      final radius = size.width * .17 + i * 9;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(-radius, -radius, radius, size.height + radius),
          Radius.circular(radius),
        ),
        lane,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ProfileTrack oldDelegate) =>
      direction != oldDelegate.direction;
}

class _AccountPlaceholder extends StatelessWidget {
  const _AccountPlaceholder();

  @override
  Widget build(BuildContext context) => const _AccountCard(
    avatar: SkeletonBlock(60, width: 60, radius: 30, color: Colors.white38),
    details: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        FractionallySizedBox(
          widthFactor: .72,
          child: SkeletonBlock(20, color: Colors.white38),
        ),
        FractionallySizedBox(
          widthFactor: .56,
          child: SkeletonBlock(12, color: Colors.white24),
        ),
        SkeletonBlock(28, width: 72, radius: 14, color: Colors.white24),
      ],
    ),
  );
}

class _ShortcutPlaceholder extends StatelessWidget {
  const _ShortcutPlaceholder(this.color);
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    height: _Shortcut.height,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
    ),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          spacing: 8,
          children: [
            SkeletonBlock(34, width: 34, radius: 12, color: Colors.white70),
            Expanded(child: SkeletonBlock(14, color: Colors.white70)),
          ],
        ),
        FractionallySizedBox(
          widthFactor: .64,
          child: SkeletonBlock(24, color: Colors.white70),
        ),
      ],
    ),
  );
}

class _SettingPlaceholder extends StatelessWidget {
  const _SettingPlaceholder(this.titleWidth);
  final double titleWidth;

  @override
  Widget build(BuildContext context) => Container(
    height: 64,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      spacing: 14,
      children: [
        const SkeletonBlock(22, width: 22, radius: 7),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              FractionallySizedBox(
                widthFactor: titleWidth,
                child: const SkeletonBlock(14),
              ),
              FractionallySizedBox(
                widthFactor: titleWidth + .24,
                child: const SkeletonBlock(11),
              ),
            ],
          ),
        ),
        const SkeletonBlock(14, width: 14),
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
        .join('\u200A');
    return ProfilePage(
      title: context.l10n.myAccount,
      subtitle: context.l10n.everythingForYourSportingJourney,
      navigation: true,
      children: [
        _AccountCard(
          onEdit: () => context.push('/profile/personal'),
          avatar: SizedBox.square(
            dimension: 60,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.lime,
              ),
              child: Center(
                child: ExcludeSemantics(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brand,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          details: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontSize: 21,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                user['phone'] != null
                    ? _displayPhone(user['phone'] as String)
                    : user['email'] as String? ?? '',
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.start,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: Color(0xEBFFFFFF),
                ),
              ),
              const SizedBox(height: 9),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0x1FFFFFFF),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0x26FFFFFF)),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    const Icon(
                      Icons.edit_outlined,
                      size: 15,
                      color: AppColors.lime,
                    ),
                    Flexible(
                      child: Text(
                        context.l10n.edit,
                        semanticsLabel: context.l10n.editProfile,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Expanded(
                child: _Shortcut(
                  title: context.l10n.favourites,
                  count: widget.data['favorites_count'] as num? ?? 0,
                  describe: context.l10n.savedPlaces,
                  icon: Icons.favorite_border_rounded,
                  color: _Shortcut.mint,
                  onTap: () async {
                    await context.push('/profile/favorites');
                    if (mounted) ref.invalidate(profileProvider);
                  },
                ),
              ),
              Expanded(
                child: _Shortcut(
                  title: context.l10n.myBookings,
                  count: widget.data['bookings_count'] as num? ?? 0,
                  describe: context.l10n.bookings,
                  icon: Icons.event_available_outlined,
                  color: _Shortcut.lime,
                  onTap: () => context.push('/profile/bookings'),
                ),
              ),
            ],
          ),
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
        for (final link in [
          (context.l10n.privacyPolicyLink, 'privacy.html', 'ShieldCheck'),
          (context.l10n.deleteAccountLink, 'delete-account.html', 'Globe'),
        ]) ...[
          ProfileRow(
            title: link.$1,
            detail: 'mudmar.com',
            icon: link.$3,
            onTap: () async {
              final uri = Uri.https('mudmar.com', '/${link.$2}');
              if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
                  context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: SelectableText(uri.toString())),
                );
              }
            },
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
                  final confirmed = await Navigator.of(context).push(
                    _settingsSheet<bool>(
                      context,
                      child: const _SignOutConfirmation(),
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
  const _Shortcut({
    required this.title,
    required this.count,
    required this.describe,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  static const mint = Color(0xFFEAF4ED);
  static const lime = Color(0xFFF0F6DA);
  static const height = 106.0;

  final String title;
  final num count;
  final String Function(String, num) describe;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final number = formatNumber(count, context.l10n.localeName);
    // Keep the localized plural form while displaying the number separately.
    final caption = describe('', count).trim();
    return Semantics(
      button: true,
      label: '$title, ${describe(number, count)}',
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: height),
              child: Stack(
                fit: StackFit.passthrough,
                children: [
                  PositionedDirectional(
                    end: -16,
                    bottom: -23,
                    child: Transform.rotate(
                      angle: Directionality.of(context) == TextDirection.rtl
                          ? -0.22
                          : 0.22,
                      child: Icon(
                        icon,
                        size: 94,
                        color: AppColors.brand.withValues(alpha: .065),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 13, 12, 12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .82),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                icon,
                                size: 21,
                                color: AppColors.brand,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                title,
                                style: const TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 19,
                              color: AppColors.ink.withValues(alpha: .72),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 7,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              number,
                              style: const TextStyle(
                                fontSize: 30,
                                height: 1.15,
                                color: AppColors.brand,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              caption,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF47665B),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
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
    this.detailDirection,
  });
  final String title, detail, icon;
  final EdgeInsetsGeometry padding;
  final double trailingSpacing;
  final TextDirection? detailDirection;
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
                    textDirection: detailDirection,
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
  late final TextEditingController first, last;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    final parts = (widget.user['name'] as String).trim().split(RegExp(r'\s+'));
    first = TextEditingController(text: parts.first);
    last = TextEditingController(text: parts.skip(1).join(' '));
  }

  @override
  void dispose() {
    first.dispose();
    last.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SettingsContent(
    title: context.l10n.editProfile,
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
            ProfileRow(
              title: context.l10n.mobileNumber,
              detail: _displayPhone(widget.user['phone'] as String? ?? '—'),
              detailDirection: TextDirection.ltr,
              icon: 'ShieldCheck',
              trailing: const Icon(Icons.lock_outline, size: 18),
            ),
            ProfileRow(
              title: context.l10n.emailAddress,
              detail:
                  '${widget.user['email'] ?? '—'}${widget.user['email_verified_at'] != null ? context.l10n.verifiedSuffix : ''}',
              icon: 'EmailShield',
              onTap: () => Navigator.of(context).push(
                _settingsSheet<void>(
                  context,
                  child: _EmailChangeForm(
                    email: widget.user['email'] as String? ?? '',
                  ),
                ),
              ),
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
                        final container = ProviderScope.containerOf(
                          context,
                          listen: false,
                        );
                        final token = ref.read(authProvider).value?.token;
                        final name = '${first.text.trim()} ${last.text.trim()}'
                            .trim();
                        await ref
                            .read(profileApiProvider)
                            .request(
                              'profile',
                              method: 'PATCH',
                              body: {'name': name},
                            );
                        if (container.read(authProvider).value?.token !=
                            token) {
                          return;
                        }
                        container
                            .read(authProvider.notifier)
                            .updateIdentity(name);
                        container.invalidate(profileProvider);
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
  Widget build(BuildContext context) => _SettingsContent(
    title: context.l10n.changePassword,
    subtitle: context.l10n.afterChangingYourPasswordSignInAgain,
    children: [
      Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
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
                        final auth = ref.read(authProvider.notifier);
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
                        await auth.clearSession();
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
  Widget build(BuildContext context) => _SettingsContent(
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
                  final container = ProviderScope.containerOf(
                    context,
                    listen: false,
                  );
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
                  container.invalidate(profileProvider);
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
            icon: 'LanguageGlobe',
            trailing: DesignAsset(
              selected == code ? 'place_imgRadio' : 'place_imgRadio1',
              size: 20,
            ),
            padding: const EdgeInsetsDirectional.fromSTEB(18, 11, 14, 11),
            trailingSpacing: 16,
            onTap: _saving ? null : () => setState(() => _selection = code),
          ),
        );
    return _SettingsContent(
      title: context.l10n.appLanguage,
      subtitle: context.l10n.chooseYourPreferredLanguage,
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

class _EmailChangeForm extends ConsumerStatefulWidget {
  const _EmailChangeForm({required this.email});
  final String email;

  @override
  ConsumerState<_EmailChangeForm> createState() => _EmailChangeFormState();
}

class _EmailChangeFormState extends ConsumerState<_EmailChangeForm> {
  final form = GlobalKey<FormState>();
  late final email = TextEditingController(text: widget.email);
  final code = TextEditingController();
  String? destination, error;
  bool busy = false;
  int remaining = 0;
  Timer? timer;

  @override
  void dispose() {
    timer?.cancel();
    email.dispose();
    code.dispose();
    super.dispose();
  }

  Future<void> submit({bool resend = false}) async {
    if (!resend && !form.currentState!.validate()) return;
    final verifying = destination != null && !resend;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final token = ref.read(authProvider).value?.token;
      final result = await ref
          .read(profileApiProvider)
          .request(
            verifying ? 'profile/email/verify' : 'profile/email',
            method: 'POST',
            body: verifying
                ? {'code': code.text.trim()}
                : {'email': destination ?? email.text.trim()},
          );
      if (!mounted || container.read(authProvider).value?.token != token) {
        return;
      }
      if (verifying) {
        container
            .read(authProvider.notifier)
            .updateIdentity(
              result['name'] as String,
              email: result['email'] as String,
            );
        container.invalidate(profileProvider);
        Navigator.pop(context);
        _saved(context);
      } else {
        setState(() {
          destination = result['email'] as String;
          code.clear();
          remaining = result['resend_after'] as int? ?? 30;
        });
        timer?.cancel();
        timer = Timer.periodic(const Duration(seconds: 1), (t) {
          if (!mounted) {
            t.cancel();
            return;
          }
          setState(() {
            if (remaining > 0) remaining--;
          });
          if (remaining == 0) t.cancel();
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _SettingsContent(
    title: context.l10n.editEmailAddress,
    subtitle: destination == null
        ? context.l10n.keepYourDetailsUpToDate
        : '${context.l10n.weSentAVerificationCodeTo} $destination',
    children: [
      Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            if (destination == null)
              _Field(
                context.l10n.emailAddress,
                email,
                keyboard: TextInputType.emailAddress,
                validator: (v) =>
                    v == null ||
                        !RegExp(
                          r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                        ).hasMatch(v.trim())
                    ? context.l10n.enterAValidEmailAddress
                    : null,
              )
            else
              _Field(
                context.l10n.digitVerificationCode,
                code,
                keyboard: TextInputType.number,
                validator: (v) =>
                    v == null || !RegExp(r'^[0-9]{6}$').hasMatch(v.trim())
                    ? context.l10n.enterTheDigitCode
                    : null,
              ),
            if (error != null) _Error(error!),
            FilledButton(
              onPressed: busy ? null : () => submit(),
              child: Text(
                busy
                    ? context.l10n.saving
                    : destination == null
                    ? context.l10n.sendCode
                    : context.l10n.verifyEmail,
              ),
            ),
            if (destination != null) ...[
              TextButton(
                onPressed: busy || remaining > 0
                    ? null
                    : () => submit(resend: true),
                child: Text(
                  remaining > 0
                      ? context.l10n.didnTReceiveACodeResendIn(
                          remaining.toString().padLeft(2, '0'),
                        )
                      : context.l10n.didnTReceiveACodeResend,
                ),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        destination = null;
                        error = null;
                      }),
                child: Text(context.l10n.editEmailAddress),
              ),
            ],
          ],
        ),
      ),
    ],
  );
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
