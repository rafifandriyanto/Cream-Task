import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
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
            onTabSelected: (_) {},
            onAddTap: () {},
          ),
        ),
      ),
    );

    for (final String label in <String>['Today', 'Calendar', 'Habits', 'Review']) {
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
        of: find.byIcon(Symbols.add),
        matching: find.byType(InkWell),
      ),
    );
    expect(add.width, greaterThanOrEqualTo(minTarget), reason: 'Add width');
    expect(add.height, greaterThanOrEqualTo(minTarget), reason: 'Add height');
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

  testWidgets('bottom nav centers and enlarges the New task button', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          bottomNavigationBar: CreamBottomNav(
            activeIndex: 0,
            onTabSelected: (_) {},
            onAddTap: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Rect addRect = tester.getRect(find.bySemanticsLabel('New task'));
    expect(addRect.center.dx, closeTo(390 / 2, 0.5));
    expect(addRect.width, greaterThanOrEqualTo(76));
    expect(addRect.height, greaterThanOrEqualTo(76));

    final Rect barRect = tester.getRect(
      find
          .descendant(
            of: find.byType(CreamBottomNav),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect(addRect.top, lessThan(barRect.top));
    expect(addRect.bottom, lessThanOrEqualTo(barRect.bottom));

    for (final String label in <String>[
      'Today',
      'Calendar',
      'Habits',
      'Review',
    ]) {
      final Size tabSize = tester.getSize(
        find.ancestor(of: find.text(label), matching: find.byType(InkWell)),
      );
      expect(
        addRect.width,
        greaterThan(tabSize.width),
        reason: 'New task should be wider than $label',
      );
      expect(
        addRect.height,
        greaterThan(tabSize.height),
        reason: 'New task should be taller than $label',
      );
    }
  });
}
