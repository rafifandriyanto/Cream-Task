import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Immutable snapshot of the Pomodoro focus timer.
class FocusTimerState {
  const FocusTimerState({
    required this.remainingSeconds,
    required this.running,
  });

  static const int totalSeconds = 25 * 60;

  final int remainingSeconds;
  final bool running;

  bool get isDefault =>
      remainingSeconds == totalSeconds && !running;

  String get formatted {
    final int minutes = remainingSeconds ~/ 60;
    final int seconds = remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  FocusTimerState copyWith({
    int? remainingSeconds,
    bool? running,
  }) {
    return FocusTimerState(
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      running: running ?? this.running,
    );
  }
}

/// Shared Pomodoro timer so the active state can be shown on Home.
class FocusTimerNotifier extends Notifier<FocusTimerState> {
  Timer? _timer;

  @override
  FocusTimerState build() {
    ref.onDispose(() => _timer?.cancel());
    return const FocusTimerState(
      remainingSeconds: FocusTimerState.totalSeconds,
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
      state = state.copyWith(remainingSeconds: FocusTimerState.totalSeconds);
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
        state = state.copyWith(remainingSeconds: 0, running: false);
      }
    });
    state = state.copyWith(running: true);
  }

  void reset() {
    _timer?.cancel();
    _timer = null;
    state = const FocusTimerState(
      remainingSeconds: FocusTimerState.totalSeconds,
      running: false,
    );
  }
}

final NotifierProvider<FocusTimerNotifier, FocusTimerState>
    focusTimerProvider =
    NotifierProvider<FocusTimerNotifier, FocusTimerState>(
  FocusTimerNotifier.new,
);
