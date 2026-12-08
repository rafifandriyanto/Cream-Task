# SDD ledger — plan: docs/superpowers/plans/2026-12-08-roadmap-6-8.md

Pre-flight: Task 1/2 both extend `HomeWidgetService` sequentially; Task 3/4 share recurrence fields (Task 4 consumes Task 3 interfaces). No conflicts found.
Task 1: complete (tests: flutter test test/data/services/home_widget_service_test.dart → 10 passed)
Task 2: complete (tests: flutter test test/data/services/home_widget_service_test.dart ? 13 passed; full suite 133 passed)
Task 3: complete (tests: recurrence_rule_test 7 passed + task_repository_test 13 passed; full suite 142 passed)
Task 4: complete (tests: add_task_recurrence_test 2 passed; full suite 144 passed)
Task 4: committed 55697e3 + follow-up 97703bc (defaults on edit). Final verification: analyze clean, 144 tests pass, debug APK built.

## Feedback pass (user-reported issues), 2026-12-08
- Logout: root cause = global button theme `minimumSize: Size.fromHeight(52)` (infinite width) breaking Row/OverflowBar layout; dialog actions now use explicit finite minimums; Settings logout card converted to full-width `OutlinedButton.icon` with bottom list padding.
- Recurrence pills: added `runSpacing: AppSpacing.sm` to the rule `Wrap`.
- Splash: deleted `CreamTaskSplashScreen` + overlay; startup goes straight to Home; native launch screen simplified to solid cream, Android 12+ splash icon transparent.
- Widgets: distinct receiver labels for launcher picker; task widget title "Today's tasks", countdown title "Countdown"; ID strings added.
- Focus widget: snapshot includes in-progress `activeSeconds`; `main.dart` listens to `focusTimerProvider`, writes only when displayed minutes change, refreshes on resume.
- Tests added: Settings logout dialog (tap → confirm → signOut), focus snapshot with active seconds.
- Verification: `flutter analyze` clean; `flutter test -j 1` → 146 passed; `flutter build apk --debug` → built.
- Pending: physical verification of logout tap, pill spacing, splash removal, widget labels/rendering, and focus widget counting during a session.
