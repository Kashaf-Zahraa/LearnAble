import 'learner_preferences.dart';

/// Extra helpers for LearnerPreferences (no change needed to the model file).
extension LearnerPrefX on LearnerPreferences {
  /// Speech rate for flutter_tts, driven by "Reading Pace".
  double get ttsRate {
    switch (pace) {
      case 'Relaxed':
        return 0.35;
      case 'Quick':
        return 0.65;
      default:
        return 0.5;
    }
  }

  /// Whether sign-language support should be shown.
  /// [available] = this lesson actually has a sign-language video.
  bool showSign(bool available) =>
      signLanguage == 'Always' ||
      (signLanguage == 'When available' && available);
}
