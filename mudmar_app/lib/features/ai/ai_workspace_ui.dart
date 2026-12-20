import 'package:flutter/material.dart';

import '../../core/design/app_theme.dart';
import '../../l10n/localization.dart';

class WorkspaceIcon extends StatelessWidget {
  const WorkspaceIcon(
    this.icon, {
    super.key,
    this.danger = false,
    this.highlight = false,
  });
  final IconData icon;
  final bool danger, highlight;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: danger
            ? colors.errorContainer
            : highlight
            ? AppColors.lime
            : AppColors.soft,
      ),
      child: Icon(icon, color: danger ? colors.error : AppColors.ink, size: 23),
    );
  }
}

class WorkspaceHeading extends StatelessWidget {
  const WorkspaceHeading(
    this.title,
    this.icon, {
    super.key,
    this.danger = false,
    this.enabled = true,
  });
  final String title;
  final IconData icon;
  final bool danger, enabled;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      WorkspaceIcon(icon, danger: danger, highlight: true),
      const SizedBox(width: 12),
      Expanded(
        child: Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ),
      IconButton(
        tooltip: context.l10n.close,
        onPressed: enabled ? () => Navigator.pop(context) : null,
        icon: const Icon(Icons.close_rounded, size: 22),
      ),
    ],
  );
}

class WorkspaceDialog extends StatelessWidget {
  const WorkspaceDialog({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
    this.danger = false,
    this.busy = false,
  });
  final String title;
  final IconData icon;
  final List<Widget> children;
  final bool danger, busy;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Dialog(
      backgroundColor: AppColors.paper,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              WorkspaceHeading(title, icon, danger: danger, enabled: !busy),
              ...children,
            ],
          ),
        ),
      ),
    ),
  );
}

class WorkspaceSheet extends StatelessWidget {
  const WorkspaceSheet({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.busy = false,
    this.error,
  });
  final String title;
  final IconData icon;
  final Widget child;
  final bool busy;
  final String? error;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    heightFactor: .84,
    child: SafeArea(
      top: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 14, 16),
            child: WorkspaceHeading(title, icon),
          ),
          if (busy && ModalRoute.isCurrentOf(context) == true)
            const LinearProgressIndicator(minHeight: 2)
          else
            const Divider(height: 2, color: AppColors.line),
          if (error != null)
            Flexible(
              flex: 1,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          Expanded(
            flex: 4,
            child: AbsorbPointer(absorbing: busy, child: child),
          ),
        ],
      ),
    ),
  );
}

class WorkspaceCard extends StatelessWidget {
  const WorkspaceCard({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: AppColors.line),
    ),
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(14), child: child),
    ),
  );
}
