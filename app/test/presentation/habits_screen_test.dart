import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/data/database/app_database.dart';
import 'package:app/data/repositories/habit_repository.dart';
import 'package:app/presentation/providers/app_providers.dart';
import 'package:app/presentation/screens/habits/habits_screen.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildScreen() {
    return ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp(theme: AppTheme.light, home: const HabitsScreen()),
    );
  }

  testWidgets('empty state offers to add the first habit', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1290, 2850);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildScreen());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('No habits yet'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Add habit'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('checking today marks the habit done and starts the streak', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1290, 2850);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final Habit habit = await HabitRepository(db).createHabit('Read 10 pages');

    await tester.pumpWidget(buildScreen());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Read 10 pages'), findsOneWidget);
    expect(find.text('No streak yet'), findsOneWidget);
    expect(find.byIcon(Symbols.check), findsNothing);

    final DateTime today = DateTime.now();
    await tester.tap(find.text('${today.day}'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byIcon(Symbols.check), findsOneWidget);
    expect(find.text('1 day streak'), findsOneWidget);

    final List<HabitEntry> entries = await db.select(db.habitEntries).get();
    expect(entries, hasLength(1));
    expect(entries.single.habitId, habit.id);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));
  });
}
