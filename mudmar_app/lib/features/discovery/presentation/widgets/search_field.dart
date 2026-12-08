import '../../../../l10n/localization.dart';
import 'package:flutter/material.dart';
import '../../../../core/design/app_theme.dart';
import '../../../../core/design/design_asset.dart';

class VenueSearchField extends StatelessWidget {
  const VenueSearchField({
    super.key,
    this.controller,
    this.onChanged,
    this.onTap,
    required this.onFilters,
    this.readOnly = false,
  });
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final VoidCallback onFilters;
  final bool readOnly;
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    onTap: onTap,
    readOnly: readOnly,
    textInputAction: TextInputAction.search,
    style: const TextStyle(fontSize: 15),
    decoration: InputDecoration(
      hintText: context.l10n.searchForAPlaceOrSport,
      hintStyle: const TextStyle(fontSize: 15, color: AppColors.muted),
      prefixIcon: const Padding(
        padding: EdgeInsets.all(16),
        child: DesignAsset('23_1336_imgIconSearch', size: 22),
      ),
      suffixIcon: IconButton(
        tooltip: context.l10n.filterSearch,
        onPressed: onFilters,
        icon: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: AppColors.soft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const DesignAsset(
            '23_1336_imgIconSlidersHorizontal',
            size: 18,
          ),
        ),
      ),
    ),
  );
}
