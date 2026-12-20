import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/design/app_theme.dart';
import '../../l10n/localization.dart';
import '../profile/profile_controller.dart';

class PaymentSchemeIcons extends StatelessWidget {
  const PaymentSchemeIcons({super.key});

  static Map<String, String> get schemes => {
    'mada': 'Mada',
    'visa_card': 'Visa',
    'master_card': 'Mastercard',
    if (defaultTargetPlatform == TargetPlatform.iOS) 'apple_pay': 'Apple Pay',
    if (defaultTargetPlatform == TargetPlatform.android)
      'google_pay': 'Google Pay',
  };

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          for (final scheme in schemes.entries)
            SvgPicture.asset(
              'assets/design/payment_${scheme.key}.svg',
              key: ValueKey(scheme.key),
              width: 38,
              height: 24,
              semanticsLabel: scheme.value,
            ),
        ],
      ),
    ),
  );
}

final onlinePaymentProvider = FutureProvider.autoDispose<bool>((ref) async {
  if (kIsWeb ||
      ![
        TargetPlatform.android,
        TargetPlatform.iOS,
      ].contains(defaultTargetPlatform)) {
    return false;
  }
  final api = ref.watch(profileApiProvider);
  const cacheKey = 'payment-options:${ApiConfig.baseUrl}';
  const lifetime = Duration(days: 7);
  SharedPreferences? preferences;
  try {
    preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(cacheKey);
    if (jsonDecode(raw ?? 'null') case {
      'online': final bool online,
      'savedAt': final int savedAt,
    }) {
      final age = DateTime.now().millisecondsSinceEpoch - savedAt;
      if (age >= 0 && age < lifetime.inMilliseconds) return online;
    }
  } catch (_) {
    // A corrupt or unavailable cache should never prevent checkout.
  }

  final options = await api.request('payment-options');
  final online = options['online'];
  if (online is! bool) throw const FormatException('Invalid payment options');
  try {
    await preferences?.setString(
      cacheKey,
      jsonEncode({
        'online': online,
        'savedAt': DateTime.now().millisecondsSinceEpoch,
      }),
    );
  } catch (_) {
    // Use the server response even if storage is unavailable.
  }
  return online;
}, retry: (count, error) => null);

Future<bool> payOnline(
  BuildContext context,
  ProfileApi api,
  String bookingId,
) async {
  final language = Localizations.localeOf(context).languageCode;
  while (context.mounted) {
    Map<String, dynamic> session;
    try {
      session = await api.request(
        'bookings/$bookingId/checkout',
        method: 'POST',
        body: {'language': language},
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.paymentUnavailable)),
        );
      }
      return false;
    }
    if (!context.mounted) return false;
    final url = session['checkout_url'] as String?;
    var closed = false;
    if (url != null) {
      final returned = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => _CheckoutWebView(
            Uri.parse(url),
            Uri.parse(session['return_url'] as String),
          ),
        ),
      );
      closed = returned != true;
    }
    if (!context.mounted) return false;
    final reference = session['reference'];
    final result = await showModalBottomSheet<String>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => PaymentCheckSheet(
        check: () => api.request(
          'payments/$reference/check',
          method: 'POST',
          body: {if (closed) 'closed': true},
        ),
      ),
    );
    if (result != 'retry') return result == 'confirmed';
  }
  return false;
}

class _CheckoutWebView extends StatefulWidget {
  const _CheckoutWebView(this.url, this.returnUrl);
  final Uri url, returnUrl;
  @override
  State<_CheckoutWebView> createState() => _CheckoutWebViewState();
}

class _CheckoutWebViewState extends State<_CheckoutWebView> {
  late final WebViewController controller;
  bool loading = true;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (request.isMainFrame &&
                uri?.scheme == 'https' &&
                uri?.origin == widget.returnUrl.origin &&
                uri?.path == widget.returnUrl.path) {
              if (mounted && ModalRoute.of(context)?.isCurrent == true) {
                Navigator.pop(context, true);
              }
              return NavigationDecision.prevent;
            }
            return uri?.scheme == 'https' || request.url == 'about:blank'
                ? NavigationDecision.navigate
                : NavigationDecision.prevent;
          },
          onPageFinished: (_) {
            if (mounted) setState(() => loading = false);
          },
          onWebResourceError: (error) {
            if (mounted && error.isForMainFrame == true) {
              setState(() => failed = true);
            }
          },
        ),
      )
      ..loadRequest(widget.url);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.l10n.payOnline),
      leading: const CloseButton(),
    ),
    body: SafeArea(
      child: failed
          ? Center(child: Text(context.l10n.paymentUnavailable))
          : Stack(
              children: [
                WebViewWidget(controller: controller),
                if (loading) const LinearProgressIndicator(),
              ],
            ),
    ),
  );
}

class PaymentCheckSheet extends StatefulWidget {
  const PaymentCheckSheet({super.key, required this.check});
  final Future<Map<String, dynamic>> Function() check;
  @override
  State<PaymentCheckSheet> createState() => _PaymentCheckSheetState();
}

class _PaymentCheckSheetState extends State<PaymentCheckSheet> {
  String? status;
  bool retryable = false;
  @override
  void initState() {
    super.initState();
    verify();
  }

  Future<void> verify() async {
    for (var attempt = 0; attempt < 3; attempt++) {
      await Future<void>.delayed(const Duration(seconds: 3));
      if (!mounted) return;
      try {
        final result = await widget.check();
        if (!mounted) return;
        if (result['status'] == 'paid' && result['confirmed'] == true) {
          Navigator.pop(context, 'confirmed');
          return;
        }
        if (result['status'] == 'pending' && attempt < 2) continue;
        setState(() {
          status = result['status'] as String? ?? 'pending';
          retryable = result['retryable'] == true;
        });
      } catch (_) {
        if (mounted) setState(() => status = 'pending');
      }
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final title = switch (status) {
      null => l.checkingPayment,
      'failed' => l.paymentFailed,
      'review' => l.paymentReview,
      _ => l.paymentPending,
    };
    return PopScope(
      canPop: status != null,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (status == null)
                const Center(
                  child: CircularProgressIndicator(color: AppColors.brand),
                )
              else
                Icon(
                  status == 'failed' ? Icons.error_outline : Icons.info_outline,
                  size: 42,
                  color: status == 'failed'
                      ? Theme.of(context).colorScheme.error
                      : AppColors.brand,
                ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (status != null) ...[
                const SizedBox(height: 20),
                if (status == 'failed' && retryable)
                  FilledButton(
                    onPressed: () => Navigator.pop(context, 'retry'),
                    child: Text(l.tryAgain),
                  ),
                if (status == 'pending')
                  FilledButton(
                    onPressed: () {
                      setState(() => status = null);
                      verify();
                    },
                    child: Text(l.checkAgain),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.close),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
