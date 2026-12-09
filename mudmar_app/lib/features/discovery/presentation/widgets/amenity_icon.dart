import 'package:flutter/material.dart';
import '../../../../core/design/app_theme.dart';

class AmenityIcon extends StatelessWidget {
  const AmenityIcon(this.name, {super.key, this.size = 22});
  final String? name;
  final double size;

  @override
  Widget build(BuildContext context) => Icon(
    switch (name) {
      'heroicon-o-sparkles' => Icons.pool_outlined,
      'heroicon-o-user-group' => Icons.groups_outlined,
      'heroicon-o-user' => Icons.person_outline,
      'heroicon-o-fire' => Icons.hot_tub_outlined,
      'heroicon-o-truck' => Icons.local_parking_outlined,
      'heroicon-o-cloud' => Icons.shower_outlined,
      'heroicon-o-lock-closed' => Icons.lock_outline,
      'heroicon-o-cake' => Icons.local_cafe_outlined,
      'heroicon-o-wifi' => Icons.wifi,
      'heroicon-o-users' => Icons.family_restroom_outlined,
      'heroicon-o-moon' => Icons.mosque_outlined,
      'heroicon-o-sun' => Icons.ac_unit,
      'heroicon-o-arrows-up-down' => Icons.elevator_outlined,
      'heroicon-o-squares-2x2' => Icons.dry_cleaning_outlined,
      'heroicon-o-heart' => Icons.restaurant_outlined,
      'heroicon-o-hand-raised' => Icons.accessible_outlined,
      'heroicon-o-arrow-path' => Icons.checkroom_outlined,
      'heroicon-o-wrench-screwdriver' => Icons.fitness_center_outlined,
      _ => Icons.check_circle_outline,
    },
    size: size,
    color: AppColors.brand,
  );
}
