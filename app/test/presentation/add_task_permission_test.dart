import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/data/database/app_database.dart';
import 'package:app/data/services/notification_service.dart';
import 'package:app/domain/entities/parsed_task.dart';
import 'package:app/presentation/providers/app_providers.dart';
import 'package:app/presentation/screens/task/add_task_screen.dart';

/// Reports "not allowed" so the rationale is shown, and never touches the
/// platform plugin.
class _DeniedNotifications extends NotificationService {
  int requested = 0;

  @override
  Future<bool> notificationsAllowed() async => false;

  @override
  Future<bool> requestPermissions() async {
    requested++;
    return true;
  }
}

void main() {
  testWidgets('a reminder asks for permission through a rationale first', (
    WidgetTester tester,
  ) async {
    final _DeniedNotifications notifications = _DeniedNotifications();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith(
            (Ref ref) => Stream<List<Category>>.value(const <Category>[]),
          ),
          notificationServiceProvider.overrideWithValue(notifications),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const AddTaskScreen()),
      ),
    );
    await tester.pump();

    // Index 0 is the AI box, index 1 is the title field.
    await tester.enterText(find.byType(TextField).at(1), 'Call the dentist');
    await tester.ensureVisible(find.text('15 min'));
    await tester.tap(find.text('15 min'));
    await tester.pump();

    await tester.tap(find.text('Create task'));
    await tester.pumpAndSettle();

    expect(find.text('Turn on reminders'), findsOneWidget);
    expect(find.textContaining('Mark done'), findsOneWidget);
    // Nothing is written and no OS prompt is requested before the user agrees.
    expect(notifications.requested, 0);
  });

  testWidgets('AddTaskScreen shows At time pill and past-reminder warning', (
    WidgetTester tester,
  ) async {
    final DateTime pastDue = DateTime.now().subtract(const Duration(hours: 2));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith(
            (Ref ref) => Stream<List<Category>>.value(const <Category>[]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: AddTaskScreen(
            initial: ParsedTask(
              title: 'Past test',
              dueDate: pastDue,
              reminderOffsetMinutes: 10,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.ensureVisible(find.text('At time'));
    expect(find.text('At time'), findsOneWidget);
    expect(
      find.text(
        'Reminder time has already passed. Pick a later date or time.',
      ),
      findsOneWidget,
    );
  });
}
