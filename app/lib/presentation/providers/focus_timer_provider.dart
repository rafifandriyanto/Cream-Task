import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_providers.dart';

/// Immutable snapshot of the Pomodoro focus timer.
class FocusTimerState {
  const FocusTimerState({
    required this.remainingSeconds,
    required this.running,
    this.activeTaskId,
  });

  static const int totalSeconds = 25 * 60;

  final int remainingSeconds;
  final bool running;
  final String? activeTaskId;

  bool get isDefault =>
      remainingSeconds == totalSeconds && !running && activeTaskId == null;

  /// Elapsed part of a session that is still open (running or paused). The
  /// focus widget adds this so its minute counter moves during a Pomodoro.
  int get inProgressSeconds =>
      activeTaskId == null ? 0 : totalSeconds - remainingSeconds;

  String get formatted {
    final int minutes = remainingSeconds ~/ 60;
    final int seconds = remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  FocusTimerState copyWith({
    int? remainingSeconds,
    bool? running,
    Object? activeTaskId = _unset,
  }) {
    return FocusTimerState(
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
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
    _activeTaskId = taskId;
    _sessionStartedAt = DateTime.now();
    state = FocusTimerState(
      remainingSeconds: FocusTimerState.totalSeconds,
      running: false,
      activeTaskId: taskId,
    );
    toggle();
  }

  void toggle() {
    if (state.running) {
      _timer?.cancel();
      _timer = null;
      state = state.copyWith(running: false);
      return;
    }
    if (state.remainingSeconds == 0) {
      state = state.copyWith(remainingSeconds: FocusTimerState.totalSeconds);
      if (_activeTaskId != null) {
        _sessionStartedAt = DateTime.now();
      }
    }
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
        _finishActiveSession(
          completed: true,
          endedAt: DateTime.now(),
          durationSeconds: FocusTimerState.totalSeconds,
        );
        state = FocusTimerState(remainingSeconds: 0, running: false);
      }
    });
    state = state.copyWith(running: true);
  }

  void reset() {
    final int elapsed = FocusTimerState.totalSeconds - state.remainingSeconds;
    if (_activeTaskId != null && elapsed > 0) {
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
    state = const FocusTimerState(
      remainingSeconds: FocusTimerState.totalSeconds,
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
    if (taskId == null || startedAt == null) {
      return;
    }
    final int duration =
        durationSeconds ??
        (FocusTimerState.totalSeconds - state.remainingSeconds);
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
