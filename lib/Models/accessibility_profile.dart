import 'package:flutter/material.dart';

/// The six accessibility profiles. `key` matches LearnerPreferences.forProfile().
class AccessibilityProfile {
  final String key;
  final String title;
  final String shortName;
  final String subtitle;
  final String description;
  final String tip;
  final IconData icon;
  final Color color;

  const AccessibilityProfile({
    required this.key,
    required this.title,
    required this.shortName,
    required this.subtitle,
    required this.description,
    required this.tip,
    required this.icon,
    required this.color,
  });

  static const all = <AccessibilityProfile>[
    AccessibilityProfile(
      key: 'vision',
      title: 'Blind or low vision',
      shortName: 'Blind',
      subtitle: 'Large text, strong contrast and lessons read aloud.',
      description:
          'For learners who cannot see the screen well. Lessons are read aloud '
          'and everything is bigger and easier to see.',
      tip:
          'This also works with your phone\'s screen reader (TalkBack or VoiceOver).',
      icon: Icons.blind_rounded,
      color: Color(0xFFE5EFFF),
    ),
    AccessibilityProfile(
      key: 'hearing',
      title: 'Deaf or hard of hearing',
      shortName: 'Deaf',
      subtitle: 'Captions always on and sign-language support.',
      description:
          'For learners who cannot hear well. Everything that is spoken is '
          'also shown as text, and sign language is shown when available.',
      tip: 'Captions appear at the bottom of the screen.',
      icon: Icons.hearing_disabled_rounded,
      color: Color(0xFFFFE7EA),
    ),
    AccessibilityProfile(
      key: 'non_verbal',
      title: 'Mute or non-verbal',
      shortName: 'Mute',
      subtitle: 'Tap to speak, simple steps and a relaxed pace.',
      description:
          'For learners who do not speak. Tap a picture button and the app '
          'says it for you. Instructions come as simple steps.',
      tip: 'The talking board is also available inside lessons.',
      icon: Icons.voice_over_off_rounded,
      color: Color(0xFFFFF1C9),
    ),
    AccessibilityProfile(
      key: 'color_blind',
      title: 'Color blind',
      shortName: 'Color blind',
      subtitle: 'Strong contrast. Colors always come with icons and words.',
      description:
          'For learners who have trouble telling colors apart. Contrast is '
          'strong and meaning is never shown by color alone.',
      tip: 'Right and wrong answers always show an icon and a word.',
      icon: Icons.contrast_rounded,
      color: Color(0xFFF2E9FF),
    ),
    AccessibilityProfile(
      key: 'autism',
      title: 'Autistic',
      shortName: 'Autistic',
      subtitle: 'Calm screens, no sudden movement, clear steps.',
      description:
          'For learners who like calm and predictable screens. Animations are '
          'off, the pace is relaxed and instructions are step by step.',
      tip: 'You always see what comes next, so there are no surprises.',
      icon: Icons.extension_rounded,
      color: Color(0xFFDDF5E7),
    ),
    AccessibilityProfile(
      key: 'adhd',
      title: 'ADHD',
      shortName: 'ADHD',
      subtitle: 'Short focus sessions and small steps.',
      description:
          'For learners who find it hard to stay focused. Work is split into '
          'small steps and a focus timer reminds you to take breaks.',
      tip: 'Finish one small step at a time and see your progress.',
      icon: Icons.bolt_rounded,
      color: Color(0xFFFFE9D6),
    ),
  ];

  static AccessibilityProfile of(String key) =>
      all.firstWhere((p) => p.key == key, orElse: () => all.first);
}
