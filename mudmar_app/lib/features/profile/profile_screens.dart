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
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (auth.value == null) {
      return DiscoveryShell(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('سجّل الدخول للوصول إلى حسابك'),
              TextButton(
                onPressed: () =>
                    requireAuth(context, () => ref.invalidate(profileProvider)),
                child: const Text('تسجيل الدخول'),
              ),
              if (auth.hasError)
                TextButton(
                  onPressed: () => ref.invalidate(authProvider),
                  child: const Text('إعادة المحاولة'),
                ),
            ],
          ),
        ),
      );
    }
    final profile = ref.watch(profileProvider);
    return profile.when(
      loading: () => const DiscoveryShell(
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => DiscoveryShell(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$error'),
              TextButton(
                onPressed: () => ref.invalidate(profileProvider),
                child: const Text('إعادة المحاولة'),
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
      title: 'حسابي',
      subtitle: 'كل ما يخص رحلتك الرياضية',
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
                          user['email'] as String,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xBFFFFFFF),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'تعديل الملف الشخصي',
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
                'المفضلة',
                '${widget.data['favorites_count']} مكان محفوظ',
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
                'حجوزاتي',
                '${widget.data['bookings_count']} حجز',
                'Dumbbell',
                () => context.push('/profile/bookings'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Text(
          'الإعدادات',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        for (final item in [
          (
            'الإشعارات',
            'البريد الإلكتروني وداخل التطبيق',
            'Bell',
            'notifications',
          ),
          ('اللغة', 'العربية', 'Globe', 'language'),
          ('الأمان', 'تغيير كلمة المرور', 'ShieldCheck', 'security'),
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
          title: busy ? 'جارٍ تسجيل الخروج…' : 'تسجيل الخروج',
          detail: 'الخروج من حسابك على هذا الجهاز',
          icon: 'LogOut',
          onTap: busy
              ? null
              : () async {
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
                        error = 'تعذر تسجيل الخروج. حاول مجددًا.';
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
  });
  final String title, detail, icon;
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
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
            const SizedBox(width: 8),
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
    title: 'معلوماتك الشخصية',
    subtitle: 'خلّ بياناتك دائمًا محدّثة',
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
                    'الاسم الأول',
                    first,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'أدخل الاسم الأول'
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: _Field('اسم العائلة', last)),
              ],
            ),
            _Field(
              'رقم الجوال',
              phone,
              hint: '+966 5X XXX XXXX',
              keyboard: TextInputType.phone,
              validator: (v) =>
                  v != null &&
                      v.trim().isNotEmpty &&
                      !RegExp(r'^\+9665[0-9]{8}$').hasMatch(v.trim())
                  ? 'أدخل رقمًا بصيغة +9665XXXXXXXX'
                  : null,
            ),
            ProfileRow(
              title: 'البريد الإلكتروني',
              detail:
                  '${widget.user['email']}${widget.user['email_verified_at'] != null ? ' · تم التحقق' : ''}',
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
              child: Text(busy ? 'جارٍ الحفظ…' : 'حفظ التغييرات'),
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
    title: 'الأمان',
    subtitle: 'كلمة مرور جديدة لحسابك',
    children: [
      Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            const _Notice(
              'اختر كلمة مرور قوية',
              'بعد التغيير، سجّل دخولك مجددًا بكلمة المرور الجديدة.',
            ),
            _Field(
              'كلمة المرور الحالية',
              current,
              secret: true,
              validator: (v) =>
                  v == null || v.isEmpty ? 'أدخل كلمة المرور الحالية' : null,
            ),
            _Field(
              'كلمة المرور الجديدة',
              password,
              secret: true,
              hint: '١٢ حرفًا تشمل أحرفًا كبيرة وصغيرة وأرقامًا',
              validator: (v) =>
                  v == null ||
                      v.length < 12 ||
                      !RegExp(r'[a-z]').hasMatch(v) ||
                      !RegExp(r'[A-Z]').hasMatch(v) ||
                      !RegExp(r'[0-9]').hasMatch(v)
                  ? 'استخدم ١٢ حرفًا تشمل أحرفًا كبيرة وصغيرة وأرقامًا'
                  : null,
            ),
            _Field(
              'تأكيد كلمة المرور',
              confirm,
              secret: true,
              hint: 'أعد إدخال كلمة المرور الجديدة',
              validator: (v) =>
                  v != password.text ? 'كلمتا المرور غير متطابقتين' : null,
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
                            'تم تغيير كلمة المرور. سجّل الدخول مجددًا.',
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
              child: Text(busy ? 'جارٍ الحفظ…' : 'حفظ كلمة المرور'),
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
    title: 'الإشعارات',
    subtitle: 'اختر كيف تصلك تحديثاتك',
    children: [
      toggle(
        'البريد الإلكتروني',
        'الطلبات والاشتراكات',
        email,
        (v) => setState(() => email = v),
      ),
      const SizedBox(height: 14),
      toggle(
        'داخل التطبيق',
        'كل جديد يخص حسابك',
        app,
        (v) => setState(() => app = v),
      ),
      const SizedBox(height: 14),
      const _Notice('أنت المتحكّم', 'يمكنك تعديل هذه الخيارات في أي وقت.'),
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
        child: Text(busy ? 'جارٍ الحفظ…' : 'حفظ التفضيلات'),
      ),
    ],
  );
}

class _LanguageScreen extends StatelessWidget {
  const _LanguageScreen();
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'لغة التطبيق',
    subtitle: 'اختر اللغة اللي تناسبك',
    children: [
      const ProfileRow(
        title: 'العربية',
        detail: 'اللغة الحالية',
        icon: 'Check',
      ),
      const SizedBox(height: 14),
      ProfileRow(
        title: 'English',
        detail: 'الإنجليزية · قريبًا',
        icon: 'LanguageGlobe',
        onTap: () => _saved(context, 'النسخة الإنجليزية غير متاحة حاليًا.'),
      ),
      const SizedBox(height: 14),
      FilledButton(
        onPressed: () {
          context.pop();
          _saved(context, 'لغة التطبيق هي العربية');
        },
        child: const Text('حفظ اللغة'),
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
            textAlign: TextAlign.right,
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

void _saved(BuildContext context, [String text = 'تم حفظ التغييرات']) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
