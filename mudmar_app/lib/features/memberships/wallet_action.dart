import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/network/api_config.dart';
import '../../l10n/localization.dart';
import '../auth/auth_controller.dart';
import '../profile/profile_controller.dart';

final walletAvailabilityProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, id) async {
      ref.watch(authProvider.select((value) => value.value?.token));
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        final available = await const MethodChannel(
          'com.mudmar/wallet',
        ).invokeMethod<bool>('isAvailable');
        if (available != true) return {'eligible': false, 'apple': false};
      }
      if (!ref.mounted) return {};
      return ref.read(profileApiProvider).request('bookings/$id/wallet');
    }, retry: (_, _) => null);

class WalletAction extends ConsumerStatefulWidget {
  const WalletAction({super.key, required this.bookingId});
  final String bookingId;

  @override
  ConsumerState<WalletAction> createState() => _WalletActionState();
}

class _WalletActionState extends ConsumerState<WalletAction> {
  static const channel = MethodChannel('com.mudmar/wallet');
  bool busy = false;

  Future<void> add(bool apple) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final result = await ref
          .read(profileApiProvider)
          .request(
            'bookings/${widget.bookingId}/wallet',
            method: 'POST',
            body: {'provider': apple ? 'apple' : 'google'},
          );
      if (!mounted) return;
      final uri = Uri.parse(result['url'] as String);
      final valid =
          uri.scheme == 'https' &&
          (apple
              ? uri.host == Uri.parse(ApiConfig.baseUrl).host &&
                    uri.path.startsWith('/api/wallet/apple/download/')
              : uri.host == 'pay.google.com' &&
                    uri.path.startsWith('/gp/v/save/'));
      if (!valid) throw const FormatException('Invalid wallet URL');
      if (apple) {
        await channel.invokeMethod<bool>('addPass', {'url': uri.toString()});
      } else if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw StateError('Wallet unavailable');
      }
    } catch (_) {
      if (mounted) {
        ref.invalidate(walletAvailabilityProvider(widget.bookingId));
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.walletAddFailed)));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb ||
        ![
          TargetPlatform.iOS,
          TargetPlatform.android,
        ].contains(defaultTargetPlatform)) {
      return const SizedBox.shrink();
    }
    final apple = defaultTargetPlatform == TargetPlatform.iOS;
    final availability = ref.watch(
      walletAvailabilityProvider(widget.bookingId),
    );
    return availability.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => TextButton(
        onPressed: () =>
            ref.invalidate(walletAvailabilityProvider(widget.bookingId)),
        child: Text(context.l10n.walletRetry),
      ),
      data: (data) {
        if (data['eligible'] != true ||
            data[apple ? 'apple' : 'google'] != true) {
          return const SizedBox.shrink();
        }
        final label = apple
            ? context.l10n.addToAppleWallet
            : context.l10n.addToGoogleWallet;
        final language = Localizations.localeOf(context).languageCode == 'ar'
            ? 'ar'
            : 'en';
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Semantics(
            button: true,
            label: busy ? context.l10n.walletAdding : label,
            enabled: !busy,
            child: SizedBox(
              width: double.infinity,
              height: apple ? 56 : (language == 'ar' ? 55 : 61),
              child: busy
                  ? const Center(child: CircularProgressIndicator())
                  : GestureDetector(
                      onTap: () => add(apple),
                      child: ExcludeSemantics(
                        child: apple
                            ? const AbsorbPointer(
                                child: UiKitView(
                                  viewType: 'com.mudmar/wallet-button',
                                ),
                              )
                            : SvgPicture.asset(
                                'assets/design/google_wallet_$language.svg',
                                fit: BoxFit.contain,
                              ),
                      ),
                    ),
            ),
          ),
        );
      },
    );
  }
}
