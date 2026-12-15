import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../l10n/localization.dart';
import '../core/widgets/feedback.dart';
import 'providers.dart';

class LanguageButton extends ConsumerWidget {
  const LanguageButton({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton(
    onPressed: () async {
      try {
        await ref
            .read(localeProvider.notifier)
            .setLocale(
              Locale(
                ref.read(localeProvider).languageCode == 'ar' ? 'en' : 'ar',
              ),
            );
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(context.l10n.unableToLoad)));
        }
      }
    },
    child: Text(
      ref.watch(localeProvider).languageCode == 'ar'
          ? context.l10n.english
          : context.l10n.arabic,
    ),
  );
}

class SignOutButton extends ConsumerWidget {
  const SignOutButton({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => TextButton(
        onPressed: session.busy
            ? null
            : () async {
                if (await confirmAction(
                  context,
                  title: context.l10n.signOut,
                  message: context.l10n.signOutBody,
                )) {
                  await session.signOut();
                }
              },
        child: Text(context.l10n.signOut),
      ),
    );
  }
}
