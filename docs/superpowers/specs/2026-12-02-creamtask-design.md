# CreamTask — Design

Date: 2026-12-02
Status: awaiting approval

## Intent

Build CreamTask, a Flutter to-do app, from the supplied PRD and the nine Stitch
HTML screens in `stitch_task_planner_mobile_ui/`. The product promise is a warm,
offline-first task list with AI-assisted capture and reminders that actually fire.

First delivery: **all nine screens rendered at design fidelity, backed by a real
local database with working task CRUD.** AI and notifications are real code with
real interfaces, but ship with a non-networked fallback so the app is fully usable
without a Firebase project.

## Goals

- Every screen in `stitch_task_planner_mobile_ui/` exists in the app and matches
  its design: colors, type scale, spacing, radii, dark-mode variants.
- Tasks, subtasks and categories persist locally across restarts.
- Progress rings compute from real subtask state, not hardcoded percentages.
- Notification scheduling code is complete (schedule, cancel, boot reschedule,
  Mark Done and Snooze actions) and testable. Actual heads-up delivery needs a
  device/emulator to observe.
- AI input parses natural language into a task draft. Works offline through a
  deterministic local parser; uses Gemini when Firebase is configured.
- `flutter analyze` clean and a debug APK builds.

## Non-goals (v1)

- Cloud sync. Settings shows a "Sync Data" row; it is inert with a "Coming in V2"
  state, not a fake success.
- Widgets, Pomodoro persistence, sharing. The Success screen's Share button opens
  the system share sheet with a text summary; nothing else.
- Authentication. The profile card in Settings is static local data.
- Firebase project provisioning. The app runs without `google-services.json`;
  `firebase_ai` is wired behind an interface and compiled out of the fallback path.

## Anti-goals

- A UI-only mock that looks finished but loses data on restart.
- Hardcoded percentages or lorem tasks left in a shipped screen.
- Stub methods that silently do nothing (e.g. a Save button that closes without
  writing).

## Constraints

- Flutter 3.50.1 / Dart 3.14 (installed at `D:\flutter`).
- Target Android and iOS from one codebase; Android is the only platform that can
  be verified in this environment.
- Fonts must be bundled, not fetched at runtime: Red Hat Display, Instrument Sans,
  Spline Sans Mono.
- Design source of truth is the HTML, not the PRD. Where they differ, HTML wins.

## Approaches considered

**Data layer — chosen: Drift.**
SQLite via `drift` + `drift_flutter`, typed tables and DAOs, `.watch()` streams
that Riverpod providers consume directly. `build_runner` produces `*.g.dart`.
Chosen because Isar `3.1.0+1` (the PRD's choice) has not shipped since January 2023
and does not support current Dart or AGP. A hand-written `sqflite` repository layer
was rejected as slower to build nine data-driven screens and losing type safety.
The `isar_community` fork was rejected as a smaller maintenance bet with no upside
here — the app needs relational queries, not document graphs.

**State — Riverpod, no codegen.**
`flutter_riverpod` with `Notifier` / `AsyncNotifier` classes. Rejected
`riverpod_generator` because it adds a second code-generation surface for
~15 providers while adding no capability the app needs. Drift already requires
`build_runner`, so this keeps one generator, not two.

**Navigation — `go_router`.**
Needed so a notification tap can deep-link to a task, and so Android/iOS get their
native push transitions from one route table.

**Icons — `material_symbols_icons` package.**
The designs are drawn with Material Symbols Outlined; Flutter's built-in
`Icons.*` is a different, Rounder-era set. Using the real symbol font preserves
fidelity and keeps icon names identical to the HTML (`auto_awesome`,
`notifications_active`, `snooze`, …).

**Duplicate screens — resolved, not dropped.**
The nine design files contain two home layouts and two detail layouts. Both are
kept, and they become modes of one screen each:

- `home_dashboard` is the base home (AI bar, date strip, task cards). The unique
  sections from `to_do_list_home` — the Upcoming meeting card and the Milestones
  progress bars — append below the task list. One scrolling home, both designs
  represented, nothing lost.
- `task_detail_dashboard` is the base detail screen. `task_detail`'s centered
  160 px ring layout becomes a "Focus" toggle in its app bar that swaps the header
  block. Same route, same data, two presentations.

This avoids shipping two near-identical routes competing for the same user intent,
which is what the raw file list would produce.

## Design system

Tokens extracted from every `code.html` (they are identical across files):

| Token | Light | Dark |
|---|---|---|
| surface | `#FFFBF0` | `#1E1E1E` |
| surfaceCard | `#FFFDF8` | `#282828` |
| surfaceContainerLow | `#FEF5E4` | — |
| surfaceContainer | `#F8ECDB` | — |
| onSurface | `#201B11` | `#F5F5F5` |
| onSurfaceVariant | `#5C5343` | `#A8A8A8` |
| primary | `#FFC107` | `#FFC107` |
| onPrimary | `#261A00` | `#261A00` |
| primarySoft | `#FFF0C2` | — |
| onPrimarySoft | `#5B4300` | — |
| success | `#4CAF50` | `#4CAF50` |
| successSoft | `#E3F5E4` | — |
| onSuccessSoft | `#1B5E20` | — |
| danger | `#C92A1D` | `#FF6B6B` |
| dangerSoft | `#FDE8E6` | — |
| onDangerSoft | `#8C1D18` | — |
| tagLavender | `#EFE8FF` | — |
| onTagLavender | `#432A7A` | — |
| outlineCard | `#F5DFAF` | `#383838` |
| outlineSubtle | `#E6D9C2` | `#2F2F2F` |
| trackNeutral | `#EDE8DE` | — |

Radii: 6 / 12 / 16 / 24 / full. Spacing scale: 4, 8, 12, 16, 20, 24, page margin 20.
Type scale: 28/34 headline-lg, 22/28 headline-lg-mobile, 18/24 headline-md,
16/22 title-md, 14/20 body-md, 13/18 body-sm, 12/16 label-md, 11/14 label-sm,
12/16 mono-sm. Two durations: 120 ms state change (ease-out), 250 ms progress fill
(`cubic-bezier(0.2, 0, 0, 1)`).

Implementation: `ThemeExtension` holding the tokens, plus a light and a dark
`ThemeData` built from it, so widgets read `context.cream.primary` and never a raw
hex. Material 3 is the base, but component defaults are overridden to the tokens
above rather than left at M3 defaults.

## Screens

| Design file | Route | Notes |
|---|---|---|
| `home_dashboard` + `to_do_list_home` | `/` | AI bar, 7-day date strip, today's tasks with rings, upcoming card, milestones |
| `add_new_task` | `/task/new` (modal) | Bottom sheet, AI box, date/time, repeat, reminder, priority, category |
| `task_detail_dashboard` + `task_detail` | `/task/:id` | Card header, subtasks, add-subtask row, Edit / Mark done, focus toggle |
| `notification_settings` | `/settings/notifications` | Heads-up, sound, vibration, snooze |
| `settings` | `/settings` | Profile, theme, notifications, sync (inert), export, log out |
| `heads_up_notification` | overlay preview | Demo route `/preview/notification` that renders the banner on a dimmed home, plus the real OS notification config |
| `success_goals` | `/goals` | Streak, trophy, tasks done / XP, Pomodoro, Share, Create new task |

## Data model

Drift tables, mirroring the PRD with additions the screens require:

- `tasks` — `id` (uuid text), `title`, `description`, `dueDate`, `priority` (0 high,
  1 medium, 2 low), `categoryId`, `isCompleted`, `isRecurring`, `recurrenceRule`
  (none/daily/weekly), `reminderOffsetMinutes`, `createdAt`, `completedAt`,
  `sortIndex`.
- `subtasks` — `id`, `taskId` (cascade delete), `title`, `isCompleted`, `sortIndex`.
- `categories` — `id`, `name`, `colorHex`. Seeded with Design, Meeting, Errands,
  Personal, Development.
- `dailyStats` — `date` (primary key), `tasksCompleted`, `xpEarned`.

Milestones are **derived** from category progress (`completed / total` per
category), not stored. The design shows one bar labelled "To-do app"; the app
shows up to three category bars. Storing a milestone table would add a concept the
PRD never defines.

XP: 10 per completed task, plus 25 once every task due that day is done. Streak is
the count of consecutive `dailyStats` rows with `tasksCompleted > 0` ending today.

## Notifications

`NotificationService` owns `flutter_local_notifications` + `timezone`:

- `init()` — `tz.initializeTimeZones()`, `tz.setLocalLocation`, Android
  initialization with an icon, Darwin `requestPermissions`.
- `schedule(task)` — `zonedSchedule` at `dueDate - reminderOffsetMinutes`, id =
  stable hash of the task uuid. Android: `Importance.max` / `Priority.high` /
  `fullScreenIntent: false`, category `reminder`, exact-and-allow-while-idle when
  permitted. iOS: `presentAlert`, `presentSound`, `interruptionLevel: timeSensitive`.
- Action buttons `MARK_DONE` and `SNOOZE` on the notification, handled in
  `onDidReceiveBackgroundNotificationResponse` on Android and in
  `onDidReceiveNotificationResponse` on iOS, with the iOS caveat documented in
  code: iOS must foreground before it can persist the change.
- `rescheduleAll()` on `BOOT_COMPLETED` (Android) and on app start.
- Snooze re-schedules at `now + snoozeMinutes` from settings.

Permission flow: a pre-permission rationale screen using the design language before
the OS prompt, covering `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM` (Android) and
`UNUserNotificationCenter` (iOS). Denied state is shown inline in Notification
Settings rather than as a dead toggle.

## AI input

`AiTaskParser` interface with two implementations:

1. `GeminiTaskParser` — `firebase_ai` `GenerativeModel`, JSON-schema-constrained
   output (`title`, `dueDate`, `dueTime`, `priority`, `category`, `recurrence`,
   `reminderMinutes`). Used only when Firebase is initialized.
2. `HeuristicTaskParser` — dependency-free regex/`DateTime` parser covering the
   design's own example ("Buy groceries tomorrow at 5 PM"), Indonesian and English
   keywords. Always available; also the fallback when Gemini throws or times out.

The provider picks Gemini when available and falls back silently to heuristics, with
a small "offline" chip in the AI box so the user knows which engine answered.

## Project layout

```
app/
  lib/
    core/theme, core/router, core/utils, core/errors
    data/models (drift), data/repositories, data/services
    domain/usecases
    presentation/providers, presentation/screens, presentation/widgets
  assets/fonts, assets/sounds
  test/
```

Created with `flutter create` at
`D:\Coding\MOBILE (Android)\aplikasi-CreamTask\app`, package id
`app.creamtask`, then filled in.

## Verification

- `flutter analyze` — zero issues.
- Unit tests: heuristic parser (10 phrases), XP/streak calculation, progress-percent
  derivation, recurrence date math.
- Widget tests: progress ring renders the computed percentage; task card renders
  priority, category and ring; empty state.
- `flutter build apk --debug` — must succeed.
- Manual: run on emulator, create task → appears on home → open detail → tick
  subtasks → ring moves → mark done → success screen counts it. Screenshot each of
  the nine screens for a fidelity pass against the HTML.

## Open calls (mine, flagged for correction)

- Dark mode ships as a real toggle; only Settings is designed dark, so the dark
  palette for the other screens is derived from its tokens.
- The Settings "Sync Data / Export Data" rows: Export writes a JSON file via the
  share sheet; Sync shows a V2 note.
- `heads_up_notification` is both a demo route and the styling reference for the
  Android notification's collapsed/expanded layout — OS notification rendering
  itself cannot be pixel-matched from Flutter.
