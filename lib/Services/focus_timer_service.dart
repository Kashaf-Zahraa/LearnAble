import 'dart:async';

import 'package:flutter/material.dart';

import '../Widgets/app_theme_controller.dart';
import 'narration_service.dart';

/// "Focus Timer" setting: counts down the chosen duration (10 / 15 / 25 min)
/// and tells the learner to take a break at the end.
///
/// Start it when a lesson opens:   FocusTimer.instance.start();
/// Stop it when the lesson closes:  FocusTimer.instance.stop();
/// Show it with the FocusTimerChip widget.
class FocusTimer extends ChangeNotifier {
  FocusTimer._();

  static final FocusTimer instance = FocusTimer._();

  Timer? _timer;
  Duration _remaining = Duration.zero;

  bool get running => _timer != null;
  Duration get remaining => _remaining;

  String get label {
    final m = _remaining.inMinutes.toString().padLeft(2, '0');
    final s = (_remaining.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void start() {
    final minutes = AppThemeController.instance.prefs.focusMinutes;
    if (minutes == null) return;
    _timer?.cancel();
    _remaining = Duration(minutes: minutes);
    _timer = Timer.periodic(const Duration(seconds: 1), _tick);
    notifyListeners();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _remaining = Duration.zero;
    notifyListeners();
  }

  /// Called when the Focus Timer setting changes while a timer is running.
  void onSettingChanged() {
    if (!running) return;
    if (AppThemeController.instance.prefs.focusMinutes == null) {
      stop();
    } else {
      start();
    }
  }

  void _tick(Timer _) {
    _remaining -= const Duration(seconds: 1);
    if (_remaining <= Duration.zero) {
      stop();
      _finished();
    } else {
      notifyListeners();
    }
  }

  void _finished() {
    const message = 'Great focus! Time for a short break.';
    appMessengerKey.currentState?.showSnackBar(
      const SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Narrator.instance.say(message);
  }
}
