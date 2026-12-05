import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_colors.dart';

void main() {
  group('CreamTask colour tokens', () {
    test('light palette matches DESIGN.md', () {
      expect(AppColors.surface, const Color(0xFFFFFBF0));
      expect(AppColors.primary, const Color(0xFFFFC107));
      expect(AppColors.onPrimary, const Color(0xFF261A00));
      expect(AppColors.outlineCard, const Color(0xFFF5DFAF));
      expect(AppPalette.light.surface, AppColors.surface);
      expect(AppPalette.light.primary, AppColors.primary);
    });

    test('dark palette matches the settings screen tokens', () {
      expect(AppColors.darkSurface, const Color(0xFF1E1E1E));
      expect(AppColors.darkSurfaceCard, const Color(0xFF282828));
      expect(AppColors.darkOnSurface, const Color(0xFFF5F5F5));
      expect(AppColors.darkOutlineCard, const Color(0xFF383838));
      expect(AppPalette.dark.surface, AppColors.darkSurface);
      expect(AppPalette.dark.danger, AppColors.darkDanger);
    });
  });
}
