import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_providers.dart';

/// Immutable snapshot of the Pomodoro focus timer.
class FocusTimerState {
  const FocusTimerState({
    required this.remainingSeconds,
    required this.running,
    this.targetSeconds = totalSeconds,
    this.isBreak = false,
    this.activeTaskId,
  });

  static const int totalSeconds = 25 * 60;
  static const List<int> focusPresetsMinutes = <int>[15, 25, 45];
  static const int breakPresetMinutes = 5;

  final int remainingSeconds;
  final int targetSeconds;
  final bool isBreak;
  final bool running;
  final String? activeTaskId;

  bool get isDefault =>
      remainingSeconds == targetSeconds && !running && activeTaskId == null;

  /// Elapsed part of a focus session that is still open (running or paused).
  /// Breaks are excluded from logged focus minutes.
  int get inProgressSeconds =>
      (activeTaskId == null && isDefault) || isBreak
      ? 0
      : (targetSeconds - remainingSeconds).clamp(0, targetSeconds);

  String get formatted {
    final int minutes = remainingSeconds ~/ 60;
    final int seconds = remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  FocusTimerState copyWith({
    int? remainingSeconds,
    int? targetSeconds,
    bool? isBreak,
    bool? running,
    Object? activeTaskId = _unset,
  }) {
    return FocusTimerState(
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      targetSeconds: targetSeconds ?? this.targetSeconds,
      isBreak: isBreak ?? this.isBreak,
      running: running ?? this.running,
      activeTaskId: activeTaskId == _unset
          ? this.activeTaskId
          : activeTaskId as String?,
    );
  }
}

const Object _unset = Object();

/// Shared Pomodoro timer so the active state can be shown on Home.
class FocusTimerNotifier extends Notifier<FocusTimerState> {
  Timer? _timer;
  String? _activeTaskId;
  DateTime? _sessionStartedAt;

  @override
  FocusTimerState build() {
    ref.onDispose(() => _timer?.cancel());
    return const FocusTimerState(
      remainingSeconds: FocusTimerState.totalSeconds,
      running: false,
    );
  }

  /// Starts (or restarts) a Pomodoro session linked to [taskId].
  void startForTask(String taskId) {
    if (state.running) {
      _finishActiveSession(completed: false, endedAt: DateTime.now());
      _timer?.cancel();
      _timer = null;
    }
    final int duration = state.isBreak
        ? FocusTimerState.totalSeconds
        : state.targetSeconds;
    _activeTaskId = taskId;
    _sessionStartedAt = DateTime.now();
    state = FocusTimerState(
      remainingSeconds: duration,
      targetSeconds: duration,
      isBreak: false,
      running: false,
      activeTaskId: taskId,
    );
    toggle();
  }

  /// Selects a focus preset ([15], [25], [45] min) or a [5] min break.
  void setPreset(int minutes, {bool isBreak = false}) {
    if (state.running) {
      _timer?.cancel();
      _timer = null;
    }
    _activeTaskId = null;
    _sessionStartedAt = null;
    final int seconds = minutes.clamp(1, 120) * 60;
    state = FocusTimerState(
      remainingSeconds: seconds,
      targetSeconds: seconds,
      isBreak: isBreak,
      running: false,
    );
  }

  void toggle() {
    if (state.running) {
      _timer?.cancel();
      _timer = null;
      state = state.copyWith(running: false);
      return;
    }
    if (state.remainingSeconds == 0) {
      state = state.copyWith(remainingSeconds: state.targetSeconds);
    }
    _sessionStartedAt ??= DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!ref.mounted) {
        timer.cancel();
        return;
      }
      if (state.remainingSeconds > 1) {
        state = state.copyWith(remainingSeconds: state.remainingSeconds - 1);
      } else {
        timer.cancel();
        _timer = null;
        if (!state.isBreak) {
          _finishActiveSession(
            completed: true,
            endedAt: DateTime.now(),
            durationSeconds: state.targetSeconds,
          );
        } else {
          _activeTaskId = null;
          _sessionStartedAt = null;
        }
        state = state.copyWith(
          remainingSeconds: 0,
          running: false,
          activeTaskId: null,
        );
      }
    });
    state = state.copyWith(running: true);
  }

  /// Marks the active session completed early (e.g. via circular swipe to
  /// finish) and records elapsed focus minutes.
  void completeNow() {
    final int elapsed = state.targetSeconds - state.remainingSeconds;
    if (!state.isBreak) {
      _finishActiveSession(
        completed: true,
        endedAt: DateTime.now(),
        durationSeconds: elapsed > 0 ? elapsed : state.targetSeconds,
      );
    }
    _timer?.cancel();
    _timer = null;
    _activeTaskId = null;
    _sessionStartedAt = null;
    state = FocusTimerState(
      remainingSeconds: state.targetSeconds,
      targetSeconds: state.targetSeconds,
      isBreak: state.isBreak,
      running: false,
    );
  }

  void reset() {
    final int elapsed = state.targetSeconds - state.remainingSeconds;
    if (elapsed > 0 && !state.isBreak) {
      _finishActiveSession(
        completed: state.remainingSeconds == 0,
        endedAt: DateTime.now(),
        durationSeconds: elapsed,
      );
    }
    _timer?.cancel();
    _timer = null;
    _activeTaskId = null;
    _sessionStartedAt = null;
    state = FocusTimerState(
      remainingSeconds: state.targetSeconds,
      targetSeconds: state.targetSeconds,
      isBreak: state.isBreak,
      running: false,
    );
  }

  void _finishActiveSession({
    required bool completed,
    required DateTime endedAt,
    int? durationSeconds,
  }) {
    final String? taskId = _activeTaskId;
    final DateTime? startedAt = _sessionStartedAt;
    if (startedAt == null) {
      return;
    }
    final int duration =
        durationSeconds ?? (state.targetSeconds - state.remainingSeconds);
    if (duration <= 0) {
      _activeTaskId = null;
      _sessionStartedAt = null;
      return;
    }
    _activeTaskId = null;
    _sessionStartedAt = null;
    unawaited(
      ref
          .read(taskRepositoryProvider)
          .recordFocusSession(
            taskId: taskId,
            startedAt: startedAt,
            endedAt: endedAt,
            durationSeconds: duration,
            completed: completed,
          )
          .catchError((Object _) {}),
    );
  }
}

final NotifierProvider<FocusTimerNotifier, FocusTimerState> focusTimerProvider =
    NotifierProvider<FocusTimerNotifier, FocusTimerState>(
      FocusTimerNotifier.new,
    );
