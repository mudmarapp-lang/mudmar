import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_client.dart';
import '../../core/design/app_theme.dart';
import '../../core/design/owner_widgets.dart';
import '../../app/providers.dart';
import '../../core/widgets/feedback.dart';
import '../../l10n/localization.dart';

class EditGuard {
  Object? owner;
  bool dirty = false;
  Future<bool> leave(BuildContext context) async =>
      !dirty ||
      await confirmAction(
        context,
        title: context.l10n.discardTitle,
        message: context.l10n.discardBody,
      );
}

final editGuardProvider = Provider<EditGuard>((ref) => EditGuard());

mixin EditorState<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  late final EditGuard _guard;
  @override
  void initState() {
    super.initState();
    _guard = ref.read(editGuardProvider);
  }

  bool busy = false;
  Object? error;
  Map<String, List<String>> fieldErrors = {};
  void changed() {
    final guard = _guard;
    guard.owner = this;
    guard.dirty = true;
  }

  void clean() {
    final guard = _guard;
    if (guard.owner == this) {
      guard.dirty = false;
      guard.owner = null;
    }
  }

  String? fieldError(String key) => fieldErrors[key]?.firstOrNull;
  Future<bool> saveOperation(Future<void> Function() operation) async {
    if (busy) return false;
    setState(() {
      busy = true;
      error = null;
      fieldErrors = {};
    });
    try {
      await operation();
      if (!mounted) return false;
      clean();
      return true;
    } catch (failure) {
      if (mounted) {
        setState(() {
          error = failure;
          if (failure is ApiFailure) fieldErrors = failure.fieldErrors;
        });
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget feedback() => error == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            error is ApiFailure && (error as ApiFailure).statusCode == 409
                ? context.l10n.conflict
                : failureMessage(context, error),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        );
  @override
  void dispose() {
    clean();
    super.dispose();
  }
}

/// Forms keep every field mounted so validation covers off-screen inputs too.
class FormScrollView extends StatelessWidget {
  const FormScrollView({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(20, 4, 20, 32),
  });
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: padding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class PlacePage extends ConsumerWidget {
  const PlacePage({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.actions = const [],
  });
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Material(
    color: AppColors.paper,
    child: Column(
      children: [
        OwnerHeader(
          title: title,
          subtitle:
              subtitle ?? ref.watch(ownerContextProvider).organization?.name,
          leading: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: const OwnerDesignIcon('back', directional: true),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/places');
              }
            },
          ),
          actions: actions,
        ),
        Expanded(child: child),
        if (footer != null) OwnerActionDock(child: footer!),
      ],
    ),
  );
}

String placeStatus(BuildContext context, String value) => switch (value) {
  'published' => context.l10n.published,
  'archived' => context.l10n.archived,
  _ => context.l10n.draft,
};
List<String> weekdays(BuildContext context) => [
  context.l10n.sunday,
  context.l10n.monday,
  context.l10n.tuesday,
  context.l10n.wednesday,
  context.l10n.thursday,
  context.l10n.friday,
  context.l10n.saturday,
];
String? numberValidation(
  BuildContext context,
  String? value,
  double min,
  double max, {
  bool optional = false,
  bool whole = false,
}) {
  if (optional && (value?.trim().isEmpty ?? true)) return null;
  final number = double.tryParse(value ?? '');
  if (number == null ||
      !number.isFinite ||
      number < min ||
      number > max ||
      (whole && number != number.truncateToDouble())) {
    return context.l10n.invalidNumber;
  }
  return null;
}
