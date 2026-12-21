import 'package:flutter/material.dart';
import '../../../../core/design/app_theme.dart';
import '../../../../core/design/design_asset.dart';

class EmptySearch extends StatelessWidget {
  const EmptySearch({
    super.key,
    required this.title,
    required this.description,
    required this.primaryLabel,
    required this.primaryIcon,
    required this.onPrimary,
    required this.secondaryLabel,
    required this.secondaryIcon,
    required this.onSecondary,
  });

  final String title, description;
  final String primaryLabel, primaryIcon, secondaryLabel, secondaryIcon;
  final VoidCallback onPrimary, onSecondary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const DesignAsset('search_empty', width: 220, height: 143),
                const SizedBox(height: 20),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.headlineMedium,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: theme.bodyLarge?.copyWith(
                    color: AppColors.muted,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 32),
                FilledButton.icon(
                  onPressed: onPrimary,
                  icon: ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      Colors.white,
                      BlendMode.srcIn,
                    ),
                    child: DesignAsset(primaryIcon, size: 20),
                  ),
                  label: Text(primaryLabel),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: onSecondary,
                  icon: DesignAsset(secondaryIcon, size: 21),
                  label: Text(
                    secondaryLabel,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
