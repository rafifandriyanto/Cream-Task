import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/presentation/widgets/cream_bottom_nav.dart';
import 'package:app/presentation/widgets/date_strip.dart';

/// Android guidance: interactive targets are at least 48x48 dp.
const double minTarget = 48;

Widget wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  testWidgets('bottom navigation tap targets meet 48dp', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          bottomNavigationBar: CreamBottomNav(
            activeIndex: 0,
            onHomeTap: () {},
            onAddTap: () {},
            onSettingsTap: () {},
          ),
        ),
      ),
    );

    for (final String label in <String>['Home', 'Settings']) {
      final Size size = tester.getSize(
        find.ancestor(
          of: find.text(label),
          matching: find.byType(InkWell),
        ),
      );
      expect(
        size.width,
        greaterThanOrEqualTo(minTarget),
        reason: '$label width',
      );
      expect(
        size.height,
        greaterThanOrEqualTo(minTarget),
        reason: '$label height',
      );
    }

    final Size add = tester.getSize(
      find.ancestor(
        of: find.text('New task'),
        matching: find.byType(InkWell),
      ),
    );
    expect(add.height, greaterThanOrEqualTo(minTarget), reason: 'New task');
  });

  testWidgets('date strip cells meet 48dp', (WidgetTester tester) async {
    await tester.pumpWidget(
      wrap(
        DateStrip(
          selected: DateTime(2026, 12, 5),
          onSelect: (DateTime _) {},
        ),
      ),
    );

    final Size cell = tester.getSize(find.byType(AnimatedContainer).first);
    expect(cell.width, greaterThanOrEqualTo(minTarget));
    expect(cell.height, greaterThanOrEqualTo(minTarget));
  });
}
