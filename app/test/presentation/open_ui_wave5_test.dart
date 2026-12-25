import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/data/database/app_database.dart';
import 'package:app/data/services/app_settings_service.dart';
import 'package:app/domain/entities/stats_snapshot.dart';
import 'package:app/presentation/providers/app_providers.dart';
import 'package:app/presentation/providers/auth_provider.dart';
import 'package:app/presentation/providers/focus_timer_provider.dart';
import 'package:app/presentation/screens/auth/profile_screen.dart';
import 'package:app/presentation/screens/home/home_screen.dart';
import 'package:app/presentation/screens/settings/settings_screen.dart';
import 'package:app/presentation/screens/task/add_task_screen.dart';
import 'package:app/presentation/widgets/feature_discovery.dart';
import 'package:app/presentation/widgets/interactive_focus_ring.dart';
import 'package:app/presentation/widgets/user_avatar.dart';

class _SignedOutAuth extends AuthController {
  @override
  AuthState build() => const AuthState();
}

class _SignedInAuth extends AuthController {
  @override
  AuthState build() => const AuthState(
    user: AppUser(
      uid: 'user-1',
      email: 'sadia@example.com',
      displayName: 'Sadia Rahman',
    ),
  );
}

Widget _reducedMotionApp(Widget home) {
  return MaterialApp(
    theme: AppTheme.light,
    builder: (BuildContext context, Widget? child) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      );
    },
    home: home,
  );
}

void _usePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1236, 2745);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Widget _smallTextScaledApp(Widget home) {
  return MaterialApp(
    theme: AppTheme.light,
    builder: (BuildContext context, Widget? child) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: true,
          textScaler: const TextScaler.linear(1.45),
        ),
        child: child!,
      );
    },
    home: home,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('AppSettings discovery persistence and replay pending flag work', () async {
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);

    final AppSettingsController notifier = container.read(
      appSettingsProvider.notifier,
    );
    await notifier.dismissHint('home_gestures');
    await notifier.markHotspotSeen('add_button');
    await notifier.markWhatsNewSeen();
    await notifier.markTourCompleted();

    AppSettings settings = container.read(appSettingsProvider);
    expect(settings.isHintDismissed('home_gestures'), isTrue);
    expect(settings.isHotspotSeen('add_button'), isTrue);
    expect(settings.seenWhatsNewVersion, AppSettings.currentWhatsNewVersion);
    expect(settings.hasCompletedTour, isTrue);

    final TourReplayController replay = container.read(
      tourReplayRequestProvider.notifier,
    );
    replay.requestReplay();
    expect(replay.hasPendingReplay, isTrue);
    replay.markReplayHandled();
    expect(replay.hasPendingReplay, isFalse);

    await notifier.resetGuidesAndHints();
    settings = container.read(appSettingsProvider);
    expect(settings.isHintDismissed('home_gestures'), isFalse);
    expect(settings.isHotspotSeen('add_button'), isFalse);
    expect(settings.seenWhatsNewVersion, '');
    expect(settings.hasCompletedTour, isFalse);
  });

  testWidgets('SpotlightHotspot shows indicator only while active', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Center(
            child: SpotlightHotspot(
              active: true,
              child: Text('Hotspot target'),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(
      find.descendant(
        of: find.byType(SpotlightHotspot),
        matching: find.byType(Stack),
      ),
      findsWidgets,
    );

    await tester.pumpWidget(
      _reducedMotionApp(
        const Scaffold(
          body: Center(
            child: SpotlightHotspot(
              active: false,
              child: Text('Hotspot target'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(SpotlightHotspot),
        matching: find.byType(Stack),
      ),
      findsNothing,
    );
  });

  testWidgets('ContextualHintBanner dismiss persists in settings', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: ContextualHintBanner(
                hintId: 'home_gestures',
                message: 'Swipe tip',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Swipe tip'), findsOneWidget);
    final Size dismissSize = tester.getSize(find.byTooltip('Dismiss tip'));
    expect(dismissSize.width, greaterThanOrEqualTo(48));
    expect(dismissSize.height, greaterThanOrEqualTo(48));
    await tester.tap(find.byTooltip('Dismiss tip'));
    await tester.pumpAndSettle();

    expect(find.text('Swipe tip'), findsNothing);
    expect(
      container.read(appSettingsProvider).isHintDismissed('home_gestures'),
      isTrue,
    );

    final ProviderContainer restored = ProviderContainer(
      overrides: [
        initialAppSettingsProvider.overrideWithValue(
          container.read(appSettingsProvider),
        ),
      ],
    );
    addTearDown(restored.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: restored,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: ContextualHintBanner(
              hintId: 'home_gestures',
              message: 'Swipe tip',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Swipe tip'), findsNothing);
  });

  testWidgets('showWhatsNewSheet lists highlights and reports user choice', (
    WidgetTester tester,
  ) async {
    _usePhoneViewport(tester);
    bool? choice;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (BuildContext context) {
            return Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () async {
                    choice = await showWhatsNewSheet(context);
                  },
                  child: const Text('Open what is new'),
                ),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Open what is new'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to CreamTask'), findsOneWidget);
    expect(find.text('Center Dock & Hold +'), findsOneWidget);
    expect(find.text('Take quick tour (15s)'), findsOneWidget);
    await tester.tap(find.text('Got it, start using'));
    await tester.pumpAndSettle();
    expect(choice, isFalse);

    await tester.tap(find.text('Open what is new'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take quick tour (15s)'));
    await tester.pumpAndSettle();
    expect(choice, isTrue);
  });

  testWidgets('showProductTourOverlay walks four spotlight steps', (
    WidgetTester tester,
  ) async {
    _usePhoneViewport(tester);
    final GlobalKey firstKey = GlobalKey();
    final GlobalKey secondKey = GlobalKey();
    final GlobalKey thirdKey = GlobalKey();
    final GlobalKey fourthKey = GlobalKey();
    bool finished = false;

    final List<CoachMarkStep> steps = <CoachMarkStep>[
      CoachMarkStep(
        targetKey: firstKey,
        title: 'First anchor',
        description: 'First description',
        icon: Symbols.timer,
      ),
      CoachMarkStep(
        targetKey: secondKey,
        title: 'Second anchor',
        description: 'Second description',
      ),
      CoachMarkStep(
        targetKey: thirdKey,
        title: 'Third anchor',
        description: 'Third description',
      ),
      CoachMarkStep(
        targetKey: fourthKey,
        title: 'Fourth anchor',
        description: 'Fourth description',
      ),
    ];

    await tester.pumpWidget(
      _reducedMotionApp(
        Builder(
          builder: (BuildContext context) {
            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('First', key: firstKey),
                    Text('Second', key: secondKey),
                    Text('Third', key: thirdKey),
                    Text('Fourth', key: fourthKey),
                    FilledButton(
                      onPressed: () {
                        showProductTourOverlay(
                          context: context,
                          steps: steps,
                          onFinished: () => finished = true,
                        );
                      },
                      child: const Text('Start tour'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Start tour'));
    await tester.pumpAndSettle();

    expect(find.text('1 / 4'), findsOneWidget);
    expect(find.text('First anchor'), findsOneWidget);
    expect(find.byIcon(Symbols.timer), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(
      tester.getSize(find.widgetWithText(TextButton, 'Skip')).height,
      greaterThanOrEqualTo(48),
    );
    expect(
      tester.getSize(find.widgetWithText(FilledButton, 'Next')).height,
      greaterThanOrEqualTo(48),
    );

    // Tapping the dimmed backdrop must not skip a step unexpectedly.
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.text('1 / 4'), findsOneWidget);

    for (int i = 2; i <= 4; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('$i / 4'), findsOneWidget);
    }
    expect(find.text('Fourth anchor'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(
      tester.getSize(find.widgetWithText(FilledButton, 'Done')).height,
      greaterThanOrEqualTo(48),
    );

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('4 / 4'), findsNothing);
    expect(finished, isTrue);
  });

  testWidgets('Tour handles Back, small screens and large text without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final GlobalKey firstKey = GlobalKey();
    final GlobalKey secondKey = GlobalKey();
    final GlobalKey thirdKey = GlobalKey();
    final GlobalKey fourthKey = GlobalKey();
    bool finished = false;

    final List<CoachMarkStep> steps = <CoachMarkStep>[
      CoachMarkStep(
        targetKey: firstKey,
        title: 'Top anchor',
        description:
            'A longer description that wraps onto several lines on a narrow screen.',
        icon: Symbols.auto_awesome,
      ),
      CoachMarkStep(
        targetKey: secondKey,
        title: 'Middle anchor',
        description:
            'Another description to check the scrollable card on compact screens.',
        icon: Symbols.bolt,
      ),
      CoachMarkStep(
        targetKey: thirdKey,
        title: 'Low anchor',
        description:
            'This card should sit above the highlighted target when needed.',
        icon: Symbols.calendar_month,
      ),
      CoachMarkStep(
        targetKey: fourthKey,
        title: 'Bottom anchor',
        description: 'The last step completes the tour from the Done button.',
        icon: Symbols.add_circle,
      ),
    ];

    await tester.pumpWidget(
      _smallTextScaledApp(
        Builder(
          builder: (BuildContext context) {
            return Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    top: 36,
                    left: 16,
                    right: 16,
                    child: Text('Top anchor target', key: firstKey),
                  ),
                  Positioned(
                    top: 176,
                    left: 16,
                    right: 16,
                    child: Text('Middle anchor target', key: secondKey),
                  ),
                  Positioned(
                    bottom: 176,
                    left: 16,
                    right: 16,
                    child: Text('Low anchor target', key: thirdKey),
                  ),
                  Positioned(
                    bottom: 32,
                    left: 16,
                    right: 16,
                    child: Text('Bottom anchor target', key: fourthKey),
                  ),
                  Center(
                    child: FilledButton(
                      onPressed: () {
                        showProductTourOverlay(
                          context: context,
                          steps: steps,
                          onFinished: () => finished = true,
                        );
                      },
                      child: const Text('Start compact tour'),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );

    Future<void> tapInView(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pump();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Start compact tour'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 4'), findsOneWidget);

    await tapInView(find.text('Next'));
    expect(find.text('2 / 4'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('1 / 4'), findsOneWidget);
    expect(finished, isFalse);

    for (int i = 2; i <= 4; i++) {
      await tapInView(find.text('Next'));
      expect(find.text('$i / 4'), findsOneWidget);
    }
    await tapInView(find.text('Done'));
    expect(find.text('4 / 4'), findsNothing);
    expect(finished, isTrue);
  });

  testWidgets('ProfileScreen avatar ring paints above the avatar fill', (
    WidgetTester tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_SignedInAuth.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ProfileScreen(),
        ),
      ),
    );
    await tester.pump();

    final Finder frameFinder = find.byType(UserAvatarFrame);
    expect(frameFinder, findsOneWidget);
    final Container frame = tester.widget<Container>(
      find.descendant(of: frameFinder, matching: find.byType(Container)).first,
    );
    expect((frame.decoration! as BoxDecoration).border, isNull);
    final BoxDecoration foreground =
        frame.foregroundDecoration! as BoxDecoration;
    expect(foreground.shape, BoxShape.circle);
    final Border border = foreground.border! as Border;
    expect(border.top.width, 3);
    expect(border.top.color, AppColors.primary);
  });

  testWidgets('HoldToStopButton paints border above the hold fill', (
    WidgetTester tester,
  ) async {
    int confirmed = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(child: HoldToStopButton(onConfirmed: () => confirmed++)),
        ),
      ),
    );

    Container button() => tester.widget<Container>(
      find.descendant(
        of: find.byType(HoldToStopButton),
        matching: find.byType(Container),
      ),
    );
    BoxDecoration foreground() => button().foregroundDecoration! as BoxDecoration;
    Border borderOf(BoxDecoration decoration) =>
        decoration.border! as Border;

    expect(borderOf(foreground()).top.color, AppColors.outlineCard);
    expect((button().decoration! as BoxDecoration).border, isNull);

    final TestGesture hold = await tester.startGesture(
      tester.getCenter(find.text('Hold to stop')),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(borderOf(foreground()).top.color, AppColors.primary);
    expect(borderOf(foreground()).top.width, 1.5);
    expect((button().decoration! as BoxDecoration).border, isNull);
    expect(find.text('Keep holding...'), findsOneWidget);

    await hold.up();
    await tester.pump();
    expect(confirmed, 0);
  });

  testWidgets('InteractiveFocusDial exposes Start focus, Finish and Hold', (
    WidgetTester tester,
  ) async {
    int toggles = 0;
    int stops = 0;
    int finishes = 0;

    Widget buildDial(FocusTimerState state) {
      return MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: SingleChildScrollView(
              child: InteractiveFocusDial(
                focus: state,
                onToggle: () => toggles++,
                onStop: () => stops++,
                onFinishEarly: () => finishes++,
              ),
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(
      buildDial(const FocusTimerState(remainingSeconds: 1500, running: false)),
    );
    expect(find.text('Start focus'), findsOneWidget);
    expect(find.text('Hold to stop'), findsNothing);
    expect(find.text('Finish'), findsNothing);
    await tester.tap(find.text('Start focus'));
    expect(toggles, 1);

    await tester.pumpWidget(
      buildDial(const FocusTimerState(remainingSeconds: 1200, running: true)),
    );
    await tester.pump();
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Finish'), findsOneWidget);
    expect(find.text('Hold to stop'), findsOneWidget);
    expect(find.byIcon(Symbols.check), findsOneWidget);

    await tester.tap(find.text('Finish'));
    expect(finishes, 1);
    await tester.tap(find.text('Pause'));
    expect(toggles, 2);

    final TestGesture hold = await tester.startGesture(
      tester.getCenter(find.text('Hold to stop')),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Keep holding...'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 850));
    await hold.up();
    await tester.pump();
    expect(stops, 1);
  });

  testWidgets('HomeScreen runs What\'s New and four-step tour automatically', (
    WidgetTester tester,
  ) async {
    _usePhoneViewport(tester);
    final ProviderContainer container = ProviderContainer(
      overrides: [
        autoDiscoveryEnabledProvider.overrideWithValue(true),
        tasksForSelectedDayProvider.overrideWith(
          (Ref ref) => Stream<List<Task>>.value(const <Task>[]),
        ),
        allTasksProvider.overrideWith(
          (Ref ref) => Stream<List<Task>>.value(const <Task>[]),
        ),
        categoriesProvider.overrideWith(
          (Ref ref) => Stream<List<Category>>.value(const <Category>[]),
        ),
        statsProvider.overrideWith(
          (Ref ref) => Stream<StatsSnapshot>.value(
            const StatsSnapshot(totalCompleted: 0, streak: 0),
          ),
        ),
        allSubtasksProvider.overrideWith(
          (Ref ref) => Stream<List<Subtask>>.value(const <Subtask>[]),
        ),
        subtasksProvider.overrideWith(
          (Ref ref, String id) =>
              Stream<List<Subtask>>.value(const <Subtask>[]),
        ),
        authControllerProvider.overrideWith(_SignedOutAuth.new),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: _reducedMotionApp(const HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to CreamTask'), findsOneWidget);
    await tester.tap(find.text('Take quick tour (15s)'));
    await tester.pumpAndSettle();

    expect(
      container.read(appSettingsProvider).seenWhatsNewVersion,
      AppSettings.currentWhatsNewVersion,
    );
    expect(find.text('1 / 4'), findsOneWidget);
    expect(find.text('Capture with AI'), findsOneWidget);

    for (int i = 2; i <= 4; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('$i / 4'), findsOneWidget);
    }
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('4 / 4'), findsNothing);
    expect(container.read(appSettingsProvider).hasCompletedTour, isTrue);
  });

  testWidgets('HomeScreen shows gesture hint when tasks exist', (
    WidgetTester tester,
  ) async {
    _usePhoneViewport(tester);
    final DateTime now = DateTime.now();
    final Task task = Task(
      id: 'task-hint',
      userId: 'local',
      title: 'Try gesture hint',
      dueDate: DateTime(now.year, now.month, now.day, 12),
      priority: 1,
      isCompleted: false,
      xpAwarded: false,
      recurrenceRule: 0,
      recurrenceDays: 0,
      recurrenceMonthDay: 0,
      createdAt: now,
      sortIndex: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tasksForSelectedDayProvider.overrideWith(
            (Ref ref) => Stream<List<Task>>.value(<Task>[task]),
          ),
          allTasksProvider.overrideWith(
            (Ref ref) => Stream<List<Task>>.value(<Task>[task]),
          ),
          categoriesProvider.overrideWith(
            (Ref ref) => Stream<List<Category>>.value(const <Category>[]),
          ),
          statsProvider.overrideWith(
            (Ref ref) => Stream<StatsSnapshot>.value(
              const StatsSnapshot(totalCompleted: 1, streak: 1),
            ),
          ),
          allSubtasksProvider.overrideWith(
            (Ref ref) => Stream<List<Subtask>>.value(const <Subtask>[]),
          ),
          subtasksProvider.overrideWith(
            (Ref ref, String id) =>
                Stream<List<Subtask>>.value(const <Subtask>[]),
          ),
          authControllerProvider.overrideWith(_SignedOutAuth.new),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pump();

    expect(
      find.byWidgetPredicate(
        (Widget widget) =>
            widget is ContextualHintBanner && widget.hintId == 'home_gestures',
      ),
      findsOneWidget,
    );
  });

  testWidgets('AddTaskScreen shows dial tip and Settings exposes guide row', (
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
    expect(
      find.byWidgetPredicate(
        (Widget widget) =>
            widget is ContextualHintBanner && widget.hintId == 'add_task_category',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Tip: tap Category to pick or clear one, or tap New to create your own.',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (Widget widget) =>
            widget is ContextualHintBanner && widget.hintId == 'add_task_dial',
      ),
      findsOneWidget,
    );

    final ProviderContainer container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(_SignedOutAuth.new),
        initialAppSettingsProvider.overrideWithValue(
          const AppSettings(dismissedHints: 'home_gestures'),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: AppTheme.light, home: const SettingsScreen()),
      ),
    );
    await tester.pump();

    final Finder guideRow = find.text("Guide & What's New");
    await tester.scrollUntilVisible(
      guideRow,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(guideRow);
    await tester.pumpAndSettle();

    expect(find.text('Welcome to CreamTask'), findsOneWidget);
    await tester.tap(find.text('Take quick tour (15s)'));
    await tester.pumpAndSettle();

    expect(
      container.read(appSettingsProvider).dismissedHints,
      isEmpty,
    );
    expect(
      container.read(tourReplayRequestProvider.notifier).hasPendingReplay,
      isTrue,
    );
  });
}
