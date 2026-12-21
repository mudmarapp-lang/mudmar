import '../../l10n/localization.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/design/app_theme.dart';
import '../../core/design/design_asset.dart';
import 'auth_controller.dart';

final _authSheetProvider = Provider<_AuthSheetCoordinator>(
  (ref) => _AuthSheetCoordinator(),
);

class _AuthSheetCoordinator {
  Future<bool?>? pending;
}

/// Runs the original action only after a verified session is available.
Future<void> requireAuth(BuildContext context, VoidCallback action) async {
  final container = ProviderScope.containerOf(context);
  try {
    if (container.read(authProvider).hasError) {
      container.invalidate(authProvider);
    }
    final session = await container.read(authProvider.future);
    if (!context.mounted) return;
    if (session == null) {
      final coordinator = container.read(_authSheetProvider);
      if (coordinator.pending != null) return;
      final pending = coordinator.pending = showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: AppColors.paper,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        builder: (_) => const AuthSheet(),
      );
      final authenticated = await pending;
      coordinator.pending = null;
      if (authenticated != true || !context.mounted) return;
    }
    action();
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.unableToVerifyYourAccountPleaseTry),
        ),
      );
    }
  }
}

enum AuthStep { guest, login, register, verify }

class AuthSheet extends ConsumerStatefulWidget {
  const AuthSheet({super.key});
  @override
  ConsumerState<AuthSheet> createState() => _AuthSheetState();
}

class _AuthSheetState extends ConsumerState<AuthSheet> {
  AuthStep _step = AuthStep.guest;
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _phone = TextEditingController();
  final _code = TextEditingController();
  AuthStep _origin = AuthStep.login;
  final _codeFocus = FocusNode();
  String? _challenge, _error;
  bool _busy = false;
  DateTime? _resendAt;
  Timer? _timer;
  int get _remaining =>
      (_resendAt?.difference(DateTime.now()).inSeconds ?? 0).clamp(0, 30);

  @override
  void dispose() {
    _timer?.cancel();
    for (final controller in [_name, _phone, _code]) {
      controller.dispose();
    }
    _codeFocus.dispose();
    super.dispose();
  }

  void _go(AuthStep step) {
    FocusScope.of(context).unfocus();
    setState(() {
      _step = step;
      _error = null;
    });
  }

  void _pending(Map<String, dynamic> data) {
    _challenge = data['challenge'] as String;
    _phone.text = data['phone'] as String;
    _code.clear();
    _resendAt = DateTime.now().add(
      Duration(seconds: data['resend_after'] as int),
    );
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
      if (_remaining == 0) _timer?.cancel();
    });
    _go(AuthStep.verify);
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final controller = ref.read(authProvider.notifier);
      final data = switch (_step) {
        AuthStep.login => await controller.request('login', {
          'phone': _phone.text.trim(),
        }),
        AuthStep.register => await controller.request('register', {
          'name': _name.text.trim(),
          'phone': _phone.text.trim(),
        }),
        AuthStep.verify => await controller.request('verify-phone', {
          'challenge': _challenge,
          'code': _code.text,
        }),
        AuthStep.guest => <String, dynamic>{},
      };
      if (!mounted) return;
      if (data['verification_required'] == true) {
        _origin = _step;
        _pending(data);
      } else {
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    if (_busy || _remaining > 0) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await ref.read(authProvider.notifier).request(
        'resend-verification',
        {'challenge': _challenge},
      );
      if (mounted) _pending(data);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    bool phone = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        TextFormField(
          controller: controller,
          enabled: !_busy,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
          textAlign: phone ? TextAlign.left : TextAlign.start,
          keyboardType: phone ? TextInputType.phone : TextInputType.name,
          textDirection: phone ? TextDirection.ltr : null,
          textInputAction: phone ? TextInputAction.done : TextInputAction.next,
          autofillHints: phone
              ? const [AutofillHints.telephoneNumberNational]
              : const [AutofillHints.name],
          onFieldSubmitted: phone ? (_) => _submit() : null,
          decoration: InputDecoration(
            hintText: phone ? '05xxxxxxxx' : null,
            hintTextDirection: phone ? TextDirection.ltr : null,
            hintStyle: const TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w400,
            ),
            prefixIcon: Icon(
              phone ? Icons.phone_iphone_rounded : Icons.person_outline_rounded,
              color: AppColors.muted,
              size: 21,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 18,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: const BorderSide(color: AppColors.brand, width: 1.5),
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return context.l10n.thisFieldIsRequired;
            }
            if (phone && !RegExp(r'^0?5[0-9]{8}$').hasMatch(value.trim())) {
              return context.l10n.enterAValidMobileNumber;
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _verification() => Container(
    height: 146,
    decoration: BoxDecoration(
      color: AppColors.soft,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      children: [
        const SizedBox(height: 18),
        const SizedBox(
          width: 56,
          height: 56,
          child: Stack(
            alignment: Alignment.center,
            children: [
              DesignAsset('auth_circle', size: 56),
              DesignAsset('auth_shield'),
            ],
          ),
        ),
        const SizedBox(height: 13),
        Text(
          context.l10n.weSentAVerificationCodeTo,
          style: TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        Text(
          _phone.text,
          textDirection: TextDirection.ltr,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.brand,
          ),
        ),
      ],
    ),
  );

  Widget _digits() => Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      children: [
        ValueListenableBuilder(
          valueListenable: _code,
          builder: (context, value, _) => Row(
            children: List.generate(
              6,
              (i) => Expanded(
                child: Container(
                  height: 56,
                  margin: EdgeInsetsDirectional.only(end: i == 5 ? 0 : 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: _codeFocus.hasFocus
                          ? AppColors.brand
                          : AppColors.line,
                    ),
                  ),
                  child: Text(
                    i < value.text.length ? value.text[i] : '—',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brand,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: Semantics(
            label: context.l10n.digitVerificationCode,
            child: TextFormField(
              controller: _code,
              focusNode: _codeFocus,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              style: const TextStyle(color: Colors.transparent),
              cursorColor: Colors.transparent,
              decoration: const InputDecoration(
                fillColor: Colors.transparent,
                filled: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                counterText: '',
              ),
              enableInteractiveSelection: true,
              onFieldSubmitted: (_) => _submit(),
              validator: (value) =>
                  value?.length == 6 ? null : context.l10n.enterTheDigitCode,
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final (title, subtitle) = switch (_step) {
      AuthStep.guest => (
        context.l10n.keepYourFavouritesWithYou,
        context.l10n.saveFavouritesShareYourExperienceAndTrack,
      ),
      AuthStep.login => (
        context.l10n.welcomeBack,
        context.l10n.phoneCodeInstructions,
      ),
      AuthStep.register => (
        context.l10n.joinMudmar,
        context.l10n.phoneCodeInstructions,
      ),
      AuthStep.verify => (
        context.l10n.checkYourPhone,
        context.l10n.justOneMoreStep,
      ),
    };
    return TextButtonTheme(
      data: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.padded,
          textStyle: const TextStyle(
            fontFamily: 'ThmanyahSans',
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
            child: Form(
              key: _form,
              child: AutofillGroup(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.line,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    if (_step == AuthStep.guest) const _SavedPlaces(),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        spacing: 6,
                        children: [
                          Row(
                            children: [
                              if (_step != AuthStep.guest)
                                IconButton.filledTonal(
                                  tooltip: context.l10n.back,
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.soft,
                                    foregroundColor: AppColors.brand,
                                  ),
                                  onPressed: _busy
                                      ? null
                                      : () => _go(
                                          _step == AuthStep.verify
                                              ? _origin
                                              : AuthStep.guest,
                                        ),
                                  icon: const Icon(
                                    Icons.arrow_back_rounded,
                                    size: 21,
                                  ),
                                ),
                              Expanded(
                                child: Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.headlineMedium,
                                ),
                              ),
                              if (_step != AuthStep.guest)
                                const SizedBox(width: 48),
                            ],
                          ),
                          Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_step == AuthStep.guest) ...[
                      FilledButton(
                        onPressed: () => _go(AuthStep.login),
                        child: Text(context.l10n.signIn),
                      ),
                      FilledButton.tonal(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.soft,
                          foregroundColor: AppColors.brand,
                        ),
                        onPressed: () => _go(AuthStep.register),
                        child: Text(context.l10n.createAnAccount),
                      ),
                    ],
                    if (_step == AuthStep.register) ...[
                      _field(context.l10n.fullName, _name),
                    ],
                    if (_step == AuthStep.login || _step == AuthStep.register)
                      _field(context.l10n.mobileNumber, _phone, phone: true),
                    if (_step == AuthStep.verify) ...[
                      _verification(),
                      _digits(),
                    ],
                    if (_error != null)
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    if (_step != AuthStep.guest)
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(switch (_step) {
                                AuthStep.register => context.l10n.createAccount,
                                AuthStep.verify => context.l10n.verifyPhone,
                                _ => context.l10n.sendCode,
                              }),
                      ),
                    if (_step == AuthStep.login)
                      TextButton(
                        onPressed: _busy ? null : () => _go(AuthStep.register),
                        child: Text(context.l10n.newToMudmarCreateAnAccount),
                      ),
                    if (_step == AuthStep.register)
                      TextButton(
                        onPressed: _busy ? null : () => _go(AuthStep.login),
                        child: Text(context.l10n.alreadyHaveAnAccountSignIn),
                      ),
                    if (_step == AuthStep.verify) ...[
                      TextButton(
                        onPressed: _busy || _remaining > 0 ? null : _resend,
                        child: Text(
                          _remaining > 0
                              ? context.l10n.didnTReceiveACodeResendIn(
                                  (_remaining.toString().padLeft(
                                    2,
                                    '0',
                                  )).toString(),
                                )
                              : context.l10n.didnTReceiveACodeResend,
                        ),
                      ),
                      TextButton(
                        onPressed: _busy ? null : () => _go(_origin),
                        child: Text(context.l10n.editMobileNumber),
                      ),
                    ],
                    if (_step == AuthStep.guest)
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => Navigator.pop(context, false),
                        child: Text(
                          context.l10n.continueAsAGuest,
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ),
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

class _SavedPlaces extends StatefulWidget {
  const _SavedPlaces();

  @override
  State<_SavedPlaces> createState() => _SavedPlacesState();
}

class _SavedPlacesState extends State<_SavedPlaces> {
  static const _photos = [
    'assets/design/auth_pool.jpg',
    'assets/design/auth_welcome.png',
    'assets/design/auth_football.jpg',
  ];
  Timer? _timer;
  int _page = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(const Duration(seconds: 2), (_) {
      setState(() => _page++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget photo(int index, double angle) => Transform.rotate(
      angle: angle,
      child: Container(
        width: 116,
        height: 88,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
              color: Color(0x24163C35),
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: _page.toDouble()),
            duration: const Duration(milliseconds: 750),
            curve: Curves.easeInOutCubic,
            builder: (context, position, _) {
              final offset = position - position.floor();
              final direction = Directionality.of(context) == TextDirection.rtl
                  ? -1.0
                  : 1.0;
              Widget slide(int next) => FractionalTranslation(
                key: ValueKey(position.floor() + next),
                translation: Offset(direction * (next - offset), 0),
                child: Image.asset(
                  _photos[(index + position.floor() + next) % _photos.length],
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  gaplessPlayback: true,
                ),
              );
              return Stack(
                fit: StackFit.expand,
                children: [slide(0), if (offset > 0) slide(1)],
              );
            },
          ),
        ),
      ),
    );
    return ExcludeSemantics(
      child: Center(
        child: SizedBox(
          width: 204,
          height: 120,
          child: Stack(
            children: [
              Positioned(left: 8, top: 15, child: photo(0, -.16)),
              Positioned(right: 10, top: 11, child: photo(1, .12)),
              const Positioned(
                right: 0,
                bottom: 4,
                child: CircleAvatar(
                  radius: 23,
                  backgroundColor: AppColors.paper,
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.lime,
                    child: Icon(
                      Icons.favorite_rounded,
                      color: AppColors.ink,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
