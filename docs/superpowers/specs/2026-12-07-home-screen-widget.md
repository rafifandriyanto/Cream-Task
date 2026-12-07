# Home-screen widget (Android) — design note

Date: 2026-12-07
Status: implemented

## Goal

Show today's tasks on the Android home screen and offer a one-tap entry to
Add Task. Read-only; no editing inside the widget.

## Chosen approach

Native `AppWidgetProvider` + `RemoteViews`, fed by a JSON snapshot that Flutter
writes to `SharedPreferences`. No new package, no background service, no
database access from the widget process.

Why not `home_widget`: it adds a dependency for behaviour that is ~200 lines of
Kotlin here, and the snapshot is write-once-per-task-change anyway.

## Data flow

1. `HomeWidgetService.sync` runs whenever `allTasksProvider` emits.
2. It keeps tasks due from today through the next 30 days, ordered by due time,
   capped at 100, and stores `{id,title,due,done}` under
   `flutter.creamtask.widget_tasks` (the `flutter.` prefix is what
   `shared_preferences` uses on Android).
3. The method channel `creamtask/widget` asks `TaskWidgetProvider` to redraw.
4. `onUpdate` (every 30 min and on device events) re-reads the snapshot, filters
   to the current local day, sorts unfinished first, and renders at most 5 rows
   plus a "+N more" line.

## Entry points

- Tap anywhere on the widget: opens the app.
- `+` button: opens Add Task.
  - Cold start: the intent action is stored natively and consumed once by
    `consumeLaunchAction` after the first frame.
  - App already running: `onNewIntent` pushes `addTask` over the channel so the
    router opens Add Task immediately.

## Constraints

- Offline-first: the widget only reads the last snapshot; it never touches
  Drift or the network.
- Missing platform support (tests, unsupported devices) is swallowed.
- Colours mirror `AppColors` via light/dark resource values; touch target is
  48dp.
- Non-goals: checking tasks off from the widget, per-widget configuration,
  iOS widgets, live countdown.
