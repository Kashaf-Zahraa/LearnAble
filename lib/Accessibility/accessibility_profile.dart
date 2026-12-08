
/// Accessibility profiles used by LearnAble.
enum AccessibilityProfile { blind, deaf, mute, colorBlind, autistic, adhd }

extension AccessibilityProfileDb on AccessibilityProfile {
  String get dbKey => switch (this) {
        AccessibilityProfile.blind => 'vision',
        AccessibilityProfile.deaf => 'hearing',
        AccessibilityProfile.mute => 'non_verbal',
        AccessibilityProfile.colorBlind => 'color_blind',
        AccessibilityProfile.autistic => 'autism',
        AccessibilityProfile.adhd => 'adhd',
      };

  static AccessibilityProfile fromDbKey(String key) =>
      AccessibilityProfile.values.firstWhere(
        (p) => p.dbKey == key,
        orElse: () => throw ArgumentError(
          'Unknown accessibility profile: $key',
        ),
      );
}
