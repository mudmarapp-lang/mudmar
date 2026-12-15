import 'package:flutter/material.dart';
import '../../l10n/localization.dart';
import '../network/api_client.dart';
import '../design/app_theme.dart';
import '../design/owner_widgets.dart';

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
    child: SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              CircularProgressIndicator(semanticsLabel: context.l10n.loading),
            if (!loading)
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppColors.soft,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Icon(
                  onRetry == null ? Icons.inbox_outlined : Icons.refresh,
                  color: AppColors.brand,
                  size: 32,
                ),
              ),
            const SizedBox(height: 24),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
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
    ),
  );
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  String? subject,
  Widget? preview,
}) async =>
    await showDialog<bool>(
      context: context,
      useSafeArea: false,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: AppColors.paper,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              OwnerHeader(
                title: title,
                leading: IconButton(
                  tooltip: context.l10n.cancel,
                  onPressed: () => Navigator.pop(context, false),
                  icon: const OwnerDesignIcon('back', directional: true),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (subject != null) ...[
                        OwnerValue(label: context.l10n.name, value: subject),
                        const SizedBox(height: 20),
                      ],
                      if (preview != null) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: preview,
                        ),
                        const SizedBox(height: 20),
                      ],
                      OwnerSurface(
                        radius: 14,
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          message,
                          style: const TextStyle(
                            fontSize: 17,
                            height: 1.45,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      OutlinedButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(context.l10n.cancel),
                      ),
                    ],
                  ),
                ),
              ),
              OwnerActionDock(
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(context.l10n.confirm),
                ),
              ),
            ],
          ),
        ),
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
