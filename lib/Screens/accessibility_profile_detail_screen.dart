import 'package:flutter/material.dart';

import '../Models/accessibility_profile.dart';
import '../Models/learner_preferences.dart';
import '../Services/narration_service.dart';
import '../Widgets/app_sizes.dart';
import '../Widgets/app_theme_controller.dart';
import '../Widgets/app_widgets.dart';
import '../Widgets/communication_board.dart';
import '../Widgets/screen_shell.dart';

/// Shows one profile: what it is, which settings it changes, a small
/// "try it" demo made for that profile, and a button to turn it on.
class AccessibilityProfileDetailScreen extends StatelessWidget {
  final AccessibilityProfile profile;

  const AccessibilityProfileDetailScreen({super.key, required this.profile});

  static const _labels = {
    'textSize': 'Text size',
    'contrast': 'Color contrast',
    'narration': 'Text narration',
    'captions': 'Captions',
    'signLanguage': 'Sign language',
    'reducedMotion': 'Reduced motion',
    'pace': 'Reading pace',
    'simplified': 'Simplified text',
    'focusTimer': 'Focus timer',
  };

  static String _fmt(Object? v) => v is bool ? (v ? 'On' : 'Off') : '$v';

  /// Settings that this profile changes compared with the defaults.
  List<MapEntry<String, String>> _changes() {
    final base = const LearnerPreferences().toMap();
    final next = LearnerPreferences.forProfile(profile.key).toMap();
    return [
      for (final k in next.keys)
        if (next[k] != base[k]) MapEntry(_labels[k] ?? k, _fmt(next[k])),
    ];
  }

  void _apply(BuildContext context, {required bool turnOff}) {
    final c = AppThemeController.instance;
    final messenger = ScaffoldMessenger.of(context);

    if (turnOff) {
      Narrator.instance.stop();
      c.applyProfile(null);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Profile turned off.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    c.applyProfile(profile.key);
    final message = '${profile.shortName} profile is on.';
    // Spoken if narration is now on, shown as a caption if captions are on.
    Narrator.instance.say(message);
    messenger.showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Widget _card({String? title, required Widget child}) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: AppSpace.s14),
      padding: EdgeInsets.all(AppSpace.s16),
      decoration: Fg.cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(title, style: AppText.subheading.c(Fg.ink)),
            SizedBox(height: AppSpace.s10),
          ],
          child,
        ],
      ),
    );
  }

  Widget _demo() {
    switch (profile.key) {
      case 'vision':
        return const _VisionDemo();
      case 'hearing':
        return const _HearingDemo();
      case 'non_verbal':
        return const CommunicationBoard();
      case 'color_blind':
        return const _ColorBlindDemo();
      case 'autism':
        return const _AutismDemo();
      default:
        return const _StepsDemo();
    }
  }

  String get _demoTitle {
    switch (profile.key) {
      case 'vision':
        return 'Try it: hear a lesson';
      case 'hearing':
        return 'Try it: captions and sign language';
      case 'non_verbal':
        return 'Try it: tap to talk';
      case 'color_blind':
        return 'Try it: not only colors';
      case 'autism':
        return 'Try it: a clear plan';
      default:
        return 'Try it: small steps';
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppThemeController.instance;

    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final active = c.profile == profile.key;
        final changes = _changes();

        return ScreenShell(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(title: profile.title),
              SizedBox(height: AppSpace.s16),

              _card(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: AppSize.avatar,
                      height: AppSize.avatar,
                      decoration: BoxDecoration(
                        color: profile.color,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                      ),
                      child: Icon(
                        profile.icon,
                        size: AppSize.iconXl + 6,
                        color: const Color(0xFF14213D),
                      ),
                    ),
                    SizedBox(width: AppSpace.s14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.description,
                            style: AppText.body.c(Fg.ink),
                          ),
                          SizedBox(height: AppSpace.s8),
                          Text(profile.tip, style: AppText.bodySm.c(Fg.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              _card(
                title: 'What will change',
                child: Column(
                  children: [
                    for (final e in changes)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpace.s6),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: AppSize.iconSm,
                              color: Fg.btn,
                            ),
                            SizedBox(width: AppSpace.s8),
                            Expanded(
                              child: Text(e.key, style: AppText.body.c(Fg.ink)),
                            ),
                            Text(e.value, style: AppText.label.c(Fg.btn)),
                          ],
                        ),
                      ),
                    SizedBox(height: AppSpace.s4),
                    Text(
                      'You can change any of these later in My Settings.',
                      style: AppText.caption.c(Fg.muted),
                    ),
                  ],
                ),
              ),

              _card(title: _demoTitle, child: _demo()),

              PrimaryButton(
                label: active ? 'This profile is on' : 'Use this profile',
                icon: active ? Icons.check_circle_rounded : Icons.done_rounded,
                onPressed: active
                    ? null
                    : () => _apply(context, turnOff: false),
              ),
              if (active) ...[
                SizedBox(height: AppSpace.s10),
                SecondaryButton(
                  label: 'Turn off this profile',
                  icon: Icons.close_rounded,
                  onPressed: () => _apply(context, turnOff: true),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------- demos

/// Blind / low vision: big text + hear how lessons sound.
class _VisionDemo extends StatelessWidget {
  const _VisionDemo();

  @override
  Widget build(BuildContext context) {
    const sample = 'Hello, Learner! This is how your lessons will sound.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hello, Learner!',
          style: TextStyle(
            color: Fg.ink,
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: AppSpace.s6),
        Text(
          'Big text. Strong colors. Read aloud.',
          style: TextStyle(color: Fg.muted, fontSize: 18, height: 1.4),
        ),
        SizedBox(height: AppSpace.s12),
        SizedBox(
          width: double.infinity,
          height: AppSize.button,
          child: OutlinedButton.icon(
            onPressed: () => Narrator.instance.say(sample, force: true),
            icon: const Icon(Icons.volume_up_rounded),
            label: Text('Hear a sample', style: AppText.button),
            style: OutlinedButton.styleFrom(
              foregroundColor: Fg.btn,
              side: BorderSide(color: Fg.btn, width: 2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Deaf / hard of hearing: what is spoken is also text, and a sign box.
class _HearingDemo extends StatelessWidget {
  const _HearingDemo();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 90,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Fg.chipBg,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: Fg.border, width: Fg.borderWidth),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.sign_language_rounded,
                size: AppSize.iconXl,
                color: Fg.blue,
              ),
              SizedBox(height: AppSpace.s4),
              Text(
                'Sign language interpreter',
                style: AppText.caption.c(Fg.muted),
              ),
            ],
          ),
        ),
        SizedBox(height: AppSpace.s10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            children: [
              Icon(Icons.closed_caption_rounded, color: Colors.white, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Welcome! Today we will read a short story.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Color blind: meaning is shown with an icon + a word + a color.
class _ColorBlindDemo extends StatelessWidget {
  const _ColorBlindDemo();

  Widget _chip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 6),
          Text(label, style: AppText.label.c(Fg.ink)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _chip(
              Icons.check_circle_rounded,
              'Correct',
              const Color(0xFF15803D),
            ),
            _chip(Icons.cancel_rounded, 'Try again', const Color(0xFFB91C1C)),
            _chip(
              Icons.warning_amber_rounded,
              'Not finished',
              const Color(0xFFB45309),
            ),
          ],
        ),
        SizedBox(height: AppSpace.s10),
        Text(
          'Every color comes with an icon and a word, so you never have to '
          'guess from color alone.',
          style: AppText.bodySm.c(Fg.muted),
        ),
      ],
    );
  }
}

/// Autistic: a calm, predictable "first, then" plan.
class _AutismDemo extends StatelessWidget {
  const _AutismDemo();

  Widget _step(String tag, String label, IconData icon, bool now) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: now ? Fg.tintAdaptive : Fg.chipBg,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: now ? Fg.btn : Fg.border,
            width: now ? 2.5 : Fg.borderWidth,
          ),
        ),
        child: Column(
          children: [
            Text(tag, style: AppText.captionBold.c(now ? Fg.btn : Fg.muted)),
            const SizedBox(height: 6),
            Icon(icon, color: Fg.btn, size: 28),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppText.bodySm.c(Fg.ink),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final arrow = Icon(Icons.chevron_right_rounded, color: Fg.muted, size: 20);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _step('FIRST', 'Read a story', Icons.menu_book_rounded, true),
            arrow,
            _step('THEN', 'Answer questions', Icons.edit_rounded, false),
            arrow,
            _step(
              'NEXT',
              'Take a break',
              Icons.self_improvement_rounded,
              false,
            ),
          ],
        ),
        SizedBox(height: AppSpace.s10),
        Text(
          'You always see what comes next. Nothing moves or changes suddenly.',
          style: AppText.bodySm.c(Fg.muted),
        ),
      ],
    );
  }
}

/// ADHD: one small step at a time, with visible progress.
class _StepsDemo extends StatefulWidget {
  const _StepsDemo();

  @override
  State<_StepsDemo> createState() => _StepsDemoState();
}

class _StepsDemoState extends State<_StepsDemo> {
  static const _steps = [
    'Open your lesson',
    'Read one page',
    'Answer one question',
  ];
  final Set<int> _done = {};

  @override
  Widget build(BuildContext context) {
    final finished = _done.length == _steps.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: _done.length / _steps.length,
            minHeight: 10,
            color: Fg.btn,
            backgroundColor: Fg.tintAdaptive,
          ),
        ),
        SizedBox(height: AppSpace.s8),
        for (var i = 0; i < _steps.length; i++)
          CheckboxListTile(
            value: _done.contains(i),
            onChanged: (v) => setState(() {
              if (v == true) {
                _done.add(i);
              } else {
                _done.remove(i);
              }
            }),
            contentPadding: EdgeInsets.zero,
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: Fg.btn,
            checkColor: Fg.onBtn,
            title: Text(
              _steps[i],
              style: AppText.body
                  .c(Fg.ink)
                  .copyWith(
                    decoration: _done.contains(i)
                        ? TextDecoration.lineThrough
                        : null,
                  ),
            ),
          ),
        if (finished)
          Padding(
            padding: EdgeInsets.only(top: AppSpace.s6),
            child: Text(
              'Great job! Time for a short break.',
              style: AppText.label.c(Fg.btn),
            ),
          ),
      ],
    );
  }
}
