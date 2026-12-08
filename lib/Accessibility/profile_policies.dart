import 'package:flutter/material.dart';

import 'accessibility_profile.dart';

/// Colour set for one profile. Colour is never the only signal:
/// every colour cue is paired with an icon and/or text (see ProfilePolicy.colorRedundant).
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.onSurface,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.correct,
    required this.incorrect,
  });

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color onSurface;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color correct;
  final Color incorrect;
}

/// Everything the four screens need to know about a profile.
/// Screens read these flags; they never branch on the profile name directly,
/// except for the few places noted in the screen files.
class ProfilePolicy {
  const ProfilePolicy({
    required this.profile,
    required this.label,
    required this.textScale,
    required this.minTapTarget,
    required this.palette,
    required this.ttsAutoRead,
    required this.hapticFeedback,
    required this.soundCues,
    required this.captionsAlwaysOn,
    required this.colorRedundant,
    required this.reducedMotion,
    required this.celebrationAnimation,
    required this.noTimers,
    required this.chunked,
    required this.breakEverySections,
    required this.preferSimplifiedText,
    required this.preferTextSummary,
    required this.voiceInputAllowed,
  });

  final AccessibilityProfile profile;
  final String label;

  /// Multiplier applied on top of the phone's own font size setting.
  final double textScale;

  /// Minimum height/width of buttons and answer tiles, in logical pixels.
  final double minTapTarget;
  final AppPalette palette;

  /// Read the section or question aloud when it opens.
  final bool ttsAutoRead;

  /// Vibrate on success/error (a visual cue is always shown too).
  final bool hapticFeedback;

  /// Play system sounds on success/error. Off for deaf profile.
  final bool soundCues;

  /// Show the transcript under any audio/video without the user asking.
  final bool captionsAlwaysOn;

  /// Every colour cue also has an icon and text.
  final bool colorRedundant;

  /// No auto-advance, no sliding/bouncing motion, instant page changes.
  final bool reducedMotion;

  /// Allow the short celebration animation on reward screens.
  final bool celebrationAnimation;

  /// When true, countdown timers are never shown. Currently no screen shows
  /// countdowns at all; this flag is here so any future timer respects it.
  final bool noTimers;

  /// One section / question per screen, with Back/Next buttons only.
  final bool chunked;

  /// Suggest a rest after this many sections. 0 = never.
  final int breakEverySections;

  /// Start on the simpler text when a section provides it.
  final bool preferSimplifiedText;

  /// Dashboard shows text summaries first; chart is one tap away.
  final bool preferTextSummary;

  /// Whether the app should offer speech input. False for mute profile.
  final bool voiceInputAllowed;
}

/// Shape icons used as a non-colour identifier for answer options (A, B, C, D).
const List<IconData> kOptionShapes = [
  Icons.circle,
  Icons.square,
  Icons.change_history, // triangle
  Icons.diamond,
];

const Map<AccessibilityProfile, ProfilePolicy> profilePolicies = {
  AccessibilityProfile.blind: ProfilePolicy(
    profile: AccessibilityProfile.blind,
    label: 'Blind / low vision',
    textScale: 1.4,
    minTapTarget: 64,
    palette: AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF000000),
      surface: Color(0xFF111111),
      onSurface: Color(0xFFFFFFFF),
      primary: Color(0xFFFFE600),
      onPrimary: Color(0xFF000000),
      accent: Color(0xFFFFE600),
      correct: Color(0xFF7CFC9A),
      incorrect: Color(0xFFFF8A80),
    ),
    ttsAutoRead: true,
    hapticFeedback: true,
    soundCues: true,
    captionsAlwaysOn: false,
    colorRedundant: true,
    reducedMotion: true,
    celebrationAnimation: false,
    noTimers: true,
    chunked: false,
    breakEverySections: 0,
    preferSimplifiedText: false,
    preferTextSummary: true,
    voiceInputAllowed: true,
  ),
  AccessibilityProfile.deaf: ProfilePolicy(
    profile: AccessibilityProfile.deaf,
    label: 'Deaf / hard of hearing',
    textScale: 1.15,
    minTapTarget: 48,
    palette: AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFFFFFFF),
      surface: Color(0xFFF5F7FA),
      onSurface: Color(0xFF1A1A1A),
      primary: Color(0xFF1565C0),
      onPrimary: Color(0xFFFFFFFF),
      accent: Color(0xFF1565C0),
      correct: Color(0xFF2E7D32),
      incorrect: Color(0xFFC62828),
    ),
    ttsAutoRead: false,
    hapticFeedback: true, // vibration replaces sound as the alert
    soundCues: false,
    captionsAlwaysOn: true,
    colorRedundant: true,
    reducedMotion: false,
    celebrationAnimation: true,
    noTimers: true,
    chunked: false,
    breakEverySections: 0,
    preferSimplifiedText: false,
    preferTextSummary: true,
    voiceInputAllowed: true,
  ),
  AccessibilityProfile.mute: ProfilePolicy(
    profile: AccessibilityProfile.mute,
    label: 'Mute / non-verbal',
    textScale: 1.15,
    minTapTarget: 56,
    palette: AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFFFFFFF),
      surface: Color(0xFFF5F7FA),
      onSurface: Color(0xFF1A1A1A),
      primary: Color(0xFF00695C),
      onPrimary: Color(0xFFFFFFFF),
      accent: Color(0xFF00695C),
      correct: Color(0xFF2E7D32),
      incorrect: Color(0xFFC62828),
    ),
    ttsAutoRead: false,
    hapticFeedback: true,
    soundCues: true,
    captionsAlwaysOn: false,
    colorRedundant: true,
    reducedMotion: false,
    celebrationAnimation: true,
    noTimers: true,
    chunked: false,
    breakEverySections: 0,
    preferSimplifiedText: false,
    preferTextSummary: true,
    voiceInputAllowed: false, // answers are tap/type only; no speech input
  ),
  AccessibilityProfile.colorBlind: ProfilePolicy(
    profile: AccessibilityProfile.colorBlind,
    label: 'Colour blind',
    textScale: 1.1,
    minTapTarget: 48,
    // Okabe-Ito palette: blue and orange stay distinguishable for
    // protanopia, deuteranopia and tritanopia.
    palette: AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFFFFFFF),
      surface: Color(0xFFF7F7F7),
      onSurface: Color(0xFF000000),
      primary: Color(0xFF0072B2),
      onPrimary: Color(0xFFFFFFFF),
      accent: Color(0xFFE69F00),
      correct: Color(0xFF0072B2),
      incorrect: Color(0xFFD55E00),
    ),
    ttsAutoRead: false,
    hapticFeedback: true,
    soundCues: true,
    captionsAlwaysOn: false,
    colorRedundant: true,
    reducedMotion: false,
    celebrationAnimation: true,
    noTimers: true,
    chunked: false,
    breakEverySections: 0,
    preferSimplifiedText: false,
    preferTextSummary: false,
    voiceInputAllowed: true,
  ),
  AccessibilityProfile.autistic: ProfilePolicy(
    profile: AccessibilityProfile.autistic,
    label: 'Autism spectrum',
    textScale: 1.1,
    minTapTarget: 48,
    palette: AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFF4F6F8),
      surface: Color(0xFFFFFFFF),
      onSurface: Color(0xFF2D3440),
      primary: Color(0xFF4A6FA5),
      onPrimary: Color(0xFFFFFFFF),
      accent: Color(0xFF7A9E9F),
      correct: Color(0xFF5B8C6E),
      incorrect: Color(0xFFA66A6A),
    ),
    ttsAutoRead: false,
    hapticFeedback: false, // unexpected vibration can be distressing
    soundCues: false,
    captionsAlwaysOn: false,
    colorRedundant: true,
    reducedMotion: true,
    celebrationAnimation: false,
    noTimers: true,
    chunked: true,
    breakEverySections: 0,
    preferSimplifiedText: true,
    preferTextSummary: true,
    voiceInputAllowed: true,
  ),
  AccessibilityProfile.adhd: ProfilePolicy(
    profile: AccessibilityProfile.adhd,
    label: 'ADHD',
    textScale: 1.1,
    minTapTarget: 56,
    palette: AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFFFFFFF),
      surface: Color(0xFFFFF8E1),
      onSurface: Color(0xFF1A1A1A),
      primary: Color(0xFF6A1B9A),
      onPrimary: Color(0xFFFFFFFF),
      accent: Color(0xFFFF8F00),
      correct: Color(0xFF2E7D32),
      incorrect: Color(0xFFD32F2F),
    ),
    ttsAutoRead: false,
    hapticFeedback: true,
    soundCues: true,
    captionsAlwaysOn: false,
    colorRedundant: true,
    reducedMotion: false,
    celebrationAnimation: true,
    noTimers: false, // opt-in focus timers may be added later
    chunked: true,
    breakEverySections: 3,
    preferSimplifiedText: false,
    preferTextSummary: false,
    voiceInputAllowed: true,
  ),
};

ProfilePolicy policyFor(AccessibilityProfile profile) =>
    profilePolicies[profile]!;
