import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/data/database/app_database.dart';
import 'package:app/data/services/home_widget_service.dart';

Task buildTask({
  String id = 'task-1',
  String title = 'Finish the report',
  DateTime? dueDate,
  bool done = false,
}) {
  return Task(
    id: id,
    userId: 'local',
    title: title,
    dueDate: dueDate ?? DateTime(2026, 12, 7, 9),
    priority: 1,
    isCompleted: done,
    xpAwarded: done,
    recurrenceRule: 0,
    createdAt: DateTime(2026, 1, 1),
    sortIndex: 0,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('creamtask/widget');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    channel.setMethodCallHandler(null);
  });

  test('snapshot keeps id, title, due time and completion', () {
    final List<Task> tasks = <Task>[
      buildTask(id: 'a', title: 'Alpha', dueDate: DateTime(2026, 12, 7, 9)),
      buildTask(
        id: 'b',
        title: 'Beta',
        dueDate: DateTime(2026, 12, 7, 16),
        done: true,
      ),
    ];

    final List<dynamic> json =
        jsonDecode(
              HomeWidgetService.encodeSnapshot(
                tasks,
                now: DateTime(2026, 12, 7, 12),
              ),
            )
            as List<dynamic>;

    expect(json, hasLength(2));
    expect(json.first['id'], 'a');
    expect(json.first['title'], 'Alpha');
    expect(
      json.first['due'],
      DateTime(2026, 12, 7, 9).millisecondsSinceEpoch,
    );
    expect(json.first['done'], isFalse);
    expect(json.last['done'], isTrue);
  });

  test('snapshot drops tasks outside the next 30 days', () {
    final List<Task> tasks = <Task>[
      buildTask(
        id: 'yesterday',
        title: 'Too old',
        dueDate: DateTime(2026, 12, 6, 9),
      ),
      buildTask(
        id: 'today',
        title: 'Today',
        dueDate: DateTime(2026, 12, 7, 9),
      ),
      buildTask(
        id: 'later',
        title: 'Too far',
        dueDate: DateTime(2027, 2, 7, 9),
      ),
    ];

    final List<dynamic> json =
        jsonDecode(
              HomeWidgetService.encodeSnapshot(
                tasks,
                now: DateTime(2026, 12, 7, 12),
              ),
            )
            as List<dynamic>;

    expect(json, hasLength(1));
    expect(json.single['id'], 'today');
  });

  test('snapshot is ordered by due time and capped at 100 tasks', () {
    final List<Task> tasks = List<Task>.generate(120, (int index) {
      return buildTask(
        id: '$index',
        title: 'Task $index',
        dueDate: DateTime(2026, 12, 7).add(Duration(minutes: index)),
      );
    });

    final List<dynamic> json =
        jsonDecode(
              HomeWidgetService.encodeSnapshot(
                tasks,
                now: DateTime(2026, 12, 7),
              ),
            )
            as List<dynamic>;

    expect(json, hasLength(100));
    expect(json.first['id'], '0');
    expect(json[99]['id'], '99');
  });

  test('sync stores the snapshot and asks the native widget to refresh', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final List<MethodCall> calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
          calls.add(call);
          return null;
        });

    await HomeWidgetService().sync(<Task>[
      buildTask(id: 'a', title: 'Alpha', dueDate: DateTime.now()),
    ]);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? stored = prefs.getString(HomeWidgetService.prefsKey);
    expect(stored, isNotNull);
    expect(jsonDecode(stored!), hasLength(1));
    expect(calls.single.method, 'update');
  });

  test('sync never breaks the app when the widget platform is missing', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
          throw PlatformException(code: 'UNAVAILABLE');
        });

    await expectLater(
      HomeWidgetService().sync(<Task>[
        buildTask(dueDate: DateTime.now()),
      ]),
      completes,
    );
  });

  test('consumeLaunchAction returns the pending add-task action once', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
          if (call.method == 'getPendingAction') {
            return 'add_task';
          }
          return null;
        });

    final HomeWidgetService service = HomeWidgetService();
    expect(await service.consumeLaunchAction(), 'add_task');
  });

  test('consumeLaunchAction returns null when the platform is unavailable', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
          throw PlatformException(code: 'UNAVAILABLE');
        });

    expect(await HomeWidgetService().consumeLaunchAction(), isNull);
  });

  test('listenForAddTask fires when the widget taps + while the app runs', () async {
    int calls = 0;
    HomeWidgetService().listenForAddTask(() => calls++);

    const StandardMethodCodec codec = StandardMethodCodec();
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          'creamtask/widget',
          codec.encodeMethodCall(const MethodCall('addTask')),
          (ByteData? _) {},
        );

    expect(calls, 1);
  });
}
