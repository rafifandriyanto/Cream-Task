import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/data/database/app_database.dart';
import 'package:app/presentation/providers/app_providers.dart';
import 'package:app/presentation/screens/task/add_task_screen.dart';

/// Pills used to stretch to the full sheet width because the decorated
/// container carried an `alignment`, which makes a Container fill its
/// constraints. They must shrink-wrap so Priority and Category sit side by
/// side instead of costing a screen of vertical scroll.
void main() {
  testWidgets('choice pills shrink-wrap and stay 48dp tall', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith(
            (Ref ref) => Stream<List<Category>>.value(const <Category>[]),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const AddTaskScreen()),
      ),
    );
    await tester.pump();

    final Size sheetWidth = tester.getSize(
      find.byType(SingleChildScrollView).first,
    );

    for (final String label in <String>['Low', 'Medium', 'High', 'Daily']) {
      await tester.ensureVisible(find.text(label));
      final Size pill = tester.getSize(
        find.ancestor(
          of: find.text(label),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(
        pill.width,
        lessThan(sheetWidth.width * 0.8),
        reason: '$label pill should shrink-wrap, not fill the row',
      );
      expect(pill.height, greaterThanOrEqualTo(48), reason: '$label height');
    }
  });
}
