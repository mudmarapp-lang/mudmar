import 'package:flutter/material.dart';
import '../../l10n/localization.dart';
import '../network/api_client.dart';

String failureMessage(BuildContext context, Object? failure) {
  if (failure is! ApiFailure) return context.l10n.unableToLoad;
  return switch (failure.kind) {
    ApiFailureKind.network => context.l10n.networkError,
    ApiFailureKind.unauthorized => context.l10n.sessionExpired,
    ApiFailureKind.forbidden => context.l10n.accessDenied,
    ApiFailureKind.validation => context.l10n.validationError,
    ApiFailureKind.rateLimited => context.l10n.rateLimited,
    _ => context.l10n.unableToLoad,
  };
}

class StatusView extends StatelessWidget {
  const StatusView({
    super.key,
    required this.message,
    this.loading = false,
    this.onRetry,
  });
  final String message;
  final bool loading;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loading)
            CircularProgressIndicator(semanticsLabel: context.l10n.loading),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: OutlinedButton(
                onPressed: onRetry,
                child: Text(context.l10n.retry),
              ),
            ),
        ],
      ),
    ),
  );
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.confirm),
          ),
        ],
      ),
    ) ??
    false;

abstract final class FormValidation {
  static String? required(BuildContext context, String? value) =>
      value == null || value.trim().isEmpty ? context.l10n.requiredField : null;
  static String? email(BuildContext context, String? value) {
    final missing = required(context, value);
    if (missing != null) return missing;
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value!.trim())
        ? null
        : context.l10n.invalidEmail;
  }
}
