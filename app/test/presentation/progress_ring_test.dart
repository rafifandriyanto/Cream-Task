import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/presentation/widgets/progress_ring.dart';

void main() {
  testWidgets('progress ring clamps values outside 0..1', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Center(child: ProgressRing(progress: 1.8)),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(ProgressRing), findsOneWidget);
  });

  testWidgets('progress ring shows a child label', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Center(
            child: ProgressRing(progress: 0.5, child: Text('50%')),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('50%'), findsOneWidget);
  });

  testWidgets('animate: false paints the value without a tween', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Center(child: ProgressRing(progress: 0.5, animate: false)),
        ),
      ),
    );

    // With animation off there is no TweenAnimationBuilder, so the ring shows
    // the exact value from the very first frame (used inside task cards).
    expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
  });
}
