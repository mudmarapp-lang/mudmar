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
  final _first = TextEditingController(), _last = TextEditingController();
  final _email = TextEditingController(), _password = TextEditingController();
  final _confirm = TextEditingController(), _code = TextEditingController();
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
    for (final controller in [
      _first,
      _last,
      _email,
      _password,
      _confirm,
      _code,
    ]) {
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
    _email.text = data['email'] as String;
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
          'email': _email.text.trim(),
          'password': _password.text,
        }),
        AuthStep.register => await controller.request('register', {
          'name': '${_first.text.trim()} ${_last.text.trim()}',
          'email': _email.text.trim(),
          'password': _password.text,
          'password_confirmation': _confirm.text,
        }),
        AuthStep.verify => await controller.request('verify-email', {
          'challenge': _challenge,
          'code': _code.text,
        }),
        AuthStep.guest => <String, dynamic>{},
      };
      if (!mounted) return;
      if (data['verification_required'] == true) {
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

  Future<void> _resend({String? email}) async {
    if (_busy || _remaining > 0) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await ref.read(authProvider.notifier).request(
        'resend-verification',
        {'challenge': _challenge, 'email': ?email},
      );
      if (mounted) _pending(data);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _changeEmail() async {
    var updatedEmail = _email.text;
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.editEmailAddress),
        content: TextFormField(
          initialValue: updatedEmail,
          onChanged: (value) => updatedEmail = value,
          keyboardType: TextInputType.emailAddress,
          textDirection: TextDirection.ltr,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, updatedEmail.trim()),
            child: Text(context.l10n.sendCode),
          ),
        ],
      ),
    );
    if (value != null && mounted) await _resend(email: value);
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    bool password = false,
    bool email = false,
    bool confirmation = false,
  }) => Semantics(
    label: label,
    child: Stack(
      children: [
        TextFormField(
          controller: controller,
          style: const TextStyle(fontSize: 15),
          obscureText: password,
          textAlign: TextAlign.start,
          keyboardType: email ? TextInputType.emailAddress : TextInputType.text,
          textDirection: email || password ? TextDirection.ltr : null,
          autofillHints: email
              ? const [AutofillHints.email]
              : password
              ? [
                  _step == AuthStep.register
                      ? AutofillHints.newPassword
                      : AutofillHints.password,
                ]
              : null,
          decoration: InputDecoration(
            isDense: true,
            hintText: email
                ? 'name@example.com'
                : password
                ? (confirmation
                      ? context.l10n.reEnterYourPassword
                      : _step == AuthStep.register
                      ? context.l10n.atLeastCharacters
                      : '••••••••')
                : label == context.l10n.firstName
                ? context.l10n.ahmed
                : context.l10n.alotaibi,
            hintStyle: const TextStyle(fontSize: 15, color: AppColors.ink),
            contentPadding: const EdgeInsets.fromLTRB(16, 32, 16, 14),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return context.l10n.thisFieldIsRequired;
            }
            if (email &&
                !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())) {
              return context.l10n.enterAValidEmailAddress;
            }
            if (confirmation && value != _password.text) {
              return context.l10n.passwordsDoNotMatch;
            }
            if (password &&
                !confirmation &&
                _step == AuthStep.register &&
                (value.length < 12 ||
                    !RegExp('[a-z]').hasMatch(value) ||
                    !RegExp('[A-Z]').hasMatch(value) ||
                    !RegExp('[0-9]').hasMatch(value))) {
              return context.l10n.charactersWithUppercaseAndLowercaseLettersAnd;
            }
            return null;
          },
        ),
        PositionedDirectional(
          top: 14,
          start: 16,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Text(
                label,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _panel(String title, String detail) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.soft,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            color: AppColors.brand,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          detail,
          style: const TextStyle(fontSize: 14, color: AppColors.muted),
        ),
      ],
    ),
  );

  Widget _brand() => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: SizedBox(
      height: 112,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/design/auth_welcome.png', fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0x26165D4B), Color(0xF7165D4B), AppColors.brand],
                stops: [0, .6, 1],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 18, vertical: 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.mudmar,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Spacer(),
                Text(
                  context.l10n.yourNextPlaceStartsHere,
                  style: TextStyle(fontSize: 13, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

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
          _email.text,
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
                  margin: EdgeInsetsDirectional.only(start: i == 5 ? 0 : 10),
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
        context.l10n.signInForMoreFeatures,
      ),
      AuthStep.login => (
        context.l10n.welcomeBack,
        context.l10n.signInAndContinueYourJourney,
      ),
      AuthStep.register => (
        context.l10n.joinMudmar,
        context.l10n.oneAccountForYourPlacesAndExperiences,
      ),
      AuthStep.verify => (
        context.l10n.checkYourEmail,
        context.l10n.justOneMoreStep,
      ),
    };
    return TextButtonTheme(
      data: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 21),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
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
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconButton(
                          tooltip: context.l10n.back,
                          onPressed: _busy
                              ? null
                              : () {
                                  if (_step == AuthStep.guest) {
                                    Navigator.pop(context, false);
                                  } else {
                                    _go(
                                      _step == AuthStep.verify
                                          ? AuthStep.login
                                          : AuthStep.guest,
                                    );
                                  }
                                },
                          icon: const DesignAsset('4_43_imgIconArrowRight'),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              Text(
                                subtitle,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (_step == AuthStep.guest || _step == AuthStep.login)
                      _brand(),
                    if (_step == AuthStep.guest) ...[
                      _panel(
                        context.l10n.yourFavouritesAndExperiencesTogether,
                        context.l10n.savePlacesWriteReviewsAndManageYour,
                      ),
                      FilledButton(
                        onPressed: () => _go(AuthStep.login),
                        child: Text(context.l10n.signIn),
                      ),
                      TextButton(
                        onPressed: () => _go(AuthStep.register),
                        child: Text(context.l10n.createAnAccount),
                      ),
                    ],
                    if (_step == AuthStep.register) ...[
                      _panel(
                        context.l10n.keepYourFavouritesWithYou,
                        context.l10n.saveFavouritesShareYourExperienceAndTrack,
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 10,
                        children: [
                          Expanded(
                            child: _field(context.l10n.firstName, _first),
                          ),
                          Expanded(child: _field(context.l10n.lastName, _last)),
                        ],
                      ),
                    ],
                    if (_step == AuthStep.login ||
                        _step == AuthStep.register) ...[
                      _field(context.l10n.emailAddress, _email, email: true),
                      _field(context.l10n.password, _password, password: true),
                      if (_step == AuthStep.register)
                        _field(
                          context.l10n.confirmPassword,
                          _confirm,
                          password: true,
                          confirmation: true,
                        ),
                    ],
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
                                ),
                              )
                            : Text(switch (_step) {
                                AuthStep.register => context.l10n.createAccount,
                                AuthStep.verify => context.l10n.verifyEmail,
                                _ => context.l10n.signIn,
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
                        onPressed: _busy || _remaining > 0
                            ? null
                            : _changeEmail,
                        child: Text(context.l10n.editEmailAddress),
                      ),
                    ],
                    if (_step == AuthStep.guest || _step == AuthStep.login)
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
