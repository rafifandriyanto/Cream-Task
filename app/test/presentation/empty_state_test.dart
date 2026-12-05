import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/presentation/widgets/empty_state.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: Center(child: child)),
    );
  }

  testWidgets('empty state shows the default copy', (WidgetTester tester) async {
    await tester.pumpWidget(wrap(const EmptyState()));

    expect(find.text('Nothing here yet'), findsOneWidget);
    expect(
      find.text('Add your first task and it will show up here.'),
      findsOneWidget,
    );
  });

  testWidgets('empty state renders custom copy and an action', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        EmptyState(
          title: 'All clear',
          message: 'No tasks for this day.',
          action: FilledButton(
            onPressed: () {},
            child: const Text('Add task'),
          ),
        ),
      ),
    );

    expect(find.text('All clear'), findsOneWidget);
    expect(find.text('No tasks for this day.'), findsOneWidget);
    expect(find.text('Add task'), findsOneWidget);
  });
}
