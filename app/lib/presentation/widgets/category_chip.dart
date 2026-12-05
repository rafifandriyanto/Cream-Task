import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/hex_color.dart';
import '../../data/database/app_database.dart';

/// Pastel category badge that keeps legible ink in both Light and Dark mode.
class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.category,
    this.horizontalPadding = AppSpacing.sm,
    this.verticalPadding = 2,
  });

  final Category category;
  final double horizontalPadding;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final Color background =
        colorFromHex(category.colorHex) ?? palette.surfaceContainer;
    final Color ink =
        ThemeData.estimateBrightnessForColor(background) == Brightness.light
        ? AppColors.onSurface
        : AppColors.darkOnSurface;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: verticalPadding,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.full),
      ),
      child: Text(
        category.name,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: ink,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
