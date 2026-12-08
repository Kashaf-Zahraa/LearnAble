import 'package:flutter/material.dart';

import '../Models/learner_preferences.dart';
import '../Services/focus_timer_service.dart';
import '../Services/narration_service.dart';
import '../Widgets/app_sizes.dart';
import '../Widgets/app_theme_controller.dart';
import '../Widgets/app_widgets.dart';
import '../Widgets/learner_widgets.dart';
import '../Widgets/screen_shell.dart';
import '../Models/accessibility_profile.dart';
import 'accessibility_profiles_screen.dart';

class LearnerSettingsScreen extends StatefulWidget {
  const LearnerSettingsScreen({super.key});

  @override
  State<LearnerSettingsScreen> createState() => _LearnerSettingsScreenState();
}

class _LearnerSettingsScreenState extends State<LearnerSettingsScreen> {
  // Everything lives in the global controller, so every screen gets the change.
  final AppThemeController _c = AppThemeController.instance;

  LearnerPreferences get _p => _c.prefs;

  void _update(LearnerPreferences next) {
    final old = _p;
    _c.updatePrefs(next);

    final narrator = Narrator.instance;
    if (old.narration && !next.narration) {
      narrator.stop();
    } else if (!old.narration && next.narration) {
      narrator.say('Narration is on. Lessons will be read aloud to you.');
    } else if (old.pace != next.pace && next.narration) {
      narrator.say('This is how fast I will read.');
    }

    if (old.focusTimer != next.focusTimer) {
      FocusTimer.instance.onSettingChanged();
    }
  }

  void _reset() {
    Narrator.instance.stop();
    FocusTimer.instance.stop();
    _c.resetAll();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Settings restored to default.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _chooseOption({
    required String title,
    required String current,
    required List<String> options,
    required ValueChanged<String> onSelected,
  }) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Fg.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.titleLg.c(Fg.ink)),
                const SizedBox(height: 16),
                ...options.map(
                  (option) => Material(
                    color: Colors.transparent,
                    child: ListTile(
                      title: Text(option, style: TextStyle(color: Fg.ink)),
                      trailing: option == current
                          ? Icon(Icons.check_circle_rounded, color: Fg.btn)
                          : null,
                      onTap: () => Navigator.pop(sheetContext, option),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selected != null && mounted) {
      onSelected(selected);
    }
  }

  Widget _section({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Fg.surface,
        borderRadius: BorderRadius.circular(AppRadius.sheet),
        border: Border.all(color: Fg.border, width: Fg.borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.dark, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.body
                          .c(Fg.ink)
                          .copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Text(subtitle, style: AppText.caption.c(Fg.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: Fg.border),
          ...children,
        ],
      ),
    );
  }

  Widget _optionRow({
    required String title,
    required String description,
    required String value,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          title,
          style: AppText.body.c(Fg.ink).copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(description, style: AppText.caption.c(Fg.muted)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: AppText.body
                    .c(Fg.btn)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, color: Fg.muted),
          ],
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _switchRow({
    required String title,
    required String description,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.body
                      .c(Fg.ink)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(description, style: AppText.caption.c(Fg.muted)),
              ],
            ),
          ),
          Switch(
            value: value,
            activeTrackColor: Fg.btn,
            activeThumbColor: Fg.onBtn,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  /// Live preview: every setting is visible here.
  /// Text size / dark mode / contrast / motion come from the global app theme,
  /// so this preview and the whole app always match.
  Widget _preview() {
    final p = _p;
    const greeting = 'Hello, Learner!';
    const body =
        'Your learning experience is being personalized '
        'according to your preferences.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Fg.bg,
        borderRadius: BorderRadius.circular(AppRadius.sheet),
        border: Border.all(color: Fg.border, width: Fg.borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.visibility_rounded, color: Fg.btn),
              const SizedBox(width: 8),
              Text(
                'Live Preview',
                style: TextStyle(
                  color: Fg.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            greeting,
            style: TextStyle(
              color: Fg.ink,
              fontWeight: FontWeight.bold,
              fontSize: 21,
            ),
          ),
          const SizedBox(height: 6),

          // Reading Pace: words highlight at the chosen speed (tap to replay)
          PacedText(
            body,
            key: ValueKey('pace-${p.pace}-${p.reducedMotion}'),
            style: TextStyle(color: Fg.muted, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 14),

          // Simplified Text
          InstructionText(
            text:
                'Open your lesson. Read the short story. '
                'Answer the three questions.',
            shortText: 'Read the story and answer the questions.',
            steps: const [
              'Open your lesson.',
              'Read the short story.',
              'Answer the three questions.',
            ],
            style: TextStyle(color: Fg.ink, fontSize: 14, height: 1.5),
          ),

          // Captions
          if (p.captionsVisible) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.closed_caption_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      greeting,
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Sign language (shown here as if a sign video were available)
          const SizedBox(height: 12),
          const SignLanguageView(available: true, height: 84),

          // Focus timer
          const SizedBox(height: 12),
          const Align(alignment: Alignment.centerLeft, child: FocusTimerChip()),

          const SizedBox(height: 12),

          // Narration + captions + focus timer demo
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              Narrator.instance.say('$greeting $body');
              if (p.focusMinutes != null && !FocusTimer.instance.running) {
                FocusTimer.instance.start();
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Fg.btn,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Start Learning',
                style: TextStyle(
                  color: Fg.onBtn,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        return Container(
          color: Fg.bg,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(AppSpace.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('My Settings', style: AppText.titleLg.c(Fg.ink)),
                const SizedBox(height: 6),
                Text(
                  'Make your learning experience comfortable for you.',
                  style: AppText.body.c(Fg.muted),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 16,
                      color: Color(0xFF37845A),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Changes apply immediately',
                        style: AppText.caption.c(Fg.muted),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _reset,
                      icon: const Icon(Icons.restart_alt_rounded, size: 18),
                      label: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // APPEARANCE
                _section(
                  title: 'Appearance',
                  subtitle: 'Choose how LearnAble looks.',
                  icon: Icons.palette_rounded,
                  color: const Color(0xFFE5EFFF),
                  children: [
                    _optionRow(
                      title: 'App Theme',
                      description: 'Choose light, dark, or device settings.',
                      value: _c.modeLabel,
                      onTap: () => _chooseOption(
                        title: 'App Theme',
                        current: _c.modeLabel,
                        options: const ['Light', 'Dark', 'System default'],
                        onSelected: _c.setMode,
                      ),
                    ),
                  ],
                ),

                // LEARNING AND READING
                _section(
                  title: 'Learning & Reading',
                  subtitle: 'Adjust how learning content appears.',
                  icon: Icons.menu_book_rounded,
                  color: const Color(0xFFE5EFFF),
                  children: [
                    _optionRow(
                      title: 'Text Size',
                      description: 'Choose a comfortable reading size.',
                      value: _p.textSize,
                      onTap: () => _chooseOption(
                        title: 'Text Size',
                        current: _p.textSize,
                        options: LearnerPreferences.textSizes,
                        onSelected: (v) => _update(_p.copyWith(textSize: v)),
                      ),
                    ),
                    _optionRow(
                      title: 'Simplified Text',
                      description: 'Choose how instructions are presented.',
                      value: _p.simplified,
                      onTap: () => _chooseOption(
                        title: 'Simplified Text',
                        current: _p.simplified,
                        options: LearnerPreferences.simplifiedOptions,
                        onSelected: (v) => _update(_p.copyWith(simplified: v)),
                      ),
                    ),
                    _optionRow(
                      title: 'Reading Pace',
                      description: 'Set the speed of learning content.',
                      value: _p.pace,
                      onTap: () => _chooseOption(
                        title: 'Reading Pace',
                        current: _p.pace,
                        options: LearnerPreferences.paces,
                        onSelected: (v) => _update(_p.copyWith(pace: v)),
                      ),
                    ),
                  ],
                ),

                // AUDIO AND COMMUNICATION
                _section(
                  title: 'Audio & Communication',
                  subtitle: 'Choose your audio and communication preferences.',
                  icon: Icons.headphones_rounded,
                  color: const Color(0xFFFFE7EA),
                  children: [
                    _switchRow(
                      title: 'Text Narration',
                      description: 'Read learning content aloud.',
                      value: _p.narration,
                      onChanged: (v) => _update(_p.copyWith(narration: v)),
                    ),
                    _optionRow(
                      title: 'Captions',
                      description: 'Control when captions are displayed.',
                      value: _p.captions,
                      onTap: () => _chooseOption(
                        title: 'Captions',
                        current: _p.captions,
                        options: LearnerPreferences.captionOptions,
                        onSelected: (v) => _update(_p.copyWith(captions: v)),
                      ),
                    ),
                    _optionRow(
                      title: 'Sign Language',
                      description: 'Choose sign-language support.',
                      value: _p.signLanguage,
                      onTap: () => _chooseOption(
                        title: 'Sign Language',
                        current: _p.signLanguage,
                        options: LearnerPreferences.signOptions,
                        onSelected: (v) =>
                            _update(_p.copyWith(signLanguage: v)),
                      ),
                    ),
                  ],
                ),

                // ACCESSIBILITY
                _section(
                  title: 'Accessibility',
                  subtitle: 'Make the interface easier to use.',
                  icon: Icons.accessibility_new_rounded,
                  color: const Color(0xFFF2E9FF),
                  children: [
                    _optionRow(
                      title: 'Accessibility Profile',
                      description: 'Quick setup made for your needs.',
                      value: _c.profile == null
                          ? 'None'
                          : AccessibilityProfile.of(_c.profile!).shortName,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AccessibilityProfilesScreen(),
                        ),
                      ),
                    ),
                    _optionRow(
                      title: 'Color Contrast',
                      description: 'Choose the appearance that suits you.',
                      value: _p.contrast,
                      onTap: () => _chooseOption(
                        title: 'Color Contrast',
                        current: _p.contrast,
                        options: LearnerPreferences.contrasts,
                        onSelected: (v) => _update(_p.copyWith(contrast: v)),
                      ),
                    ),
                    _switchRow(
                      title: 'Reduced Motion',
                      description: 'Reduce animations and movement.',
                      value: _p.reducedMotion,
                      onChanged: (v) => _update(_p.copyWith(reducedMotion: v)),
                    ),
                  ],
                ),

                // FOCUS AND PRODUCTIVITY
                _section(
                  title: 'Focus & Productivity',
                  subtitle: 'Set a timer for focused learning.',
                  icon: Icons.timer_rounded,
                  color: const Color(0xFFDDF5E7),
                  children: [
                    _optionRow(
                      title: 'Focus Timer',
                      description: 'Choose your preferred focus duration.',
                      value: _p.focusTimer,
                      onTap: () => _chooseOption(
                        title: 'Focus Timer',
                        current: _p.focusTimer,
                        options: LearnerPreferences.timers,
                        onSelected: (v) => _update(_p.copyWith(focusTimer: v)),
                      ),
                    ),
                  ],
                ),

                // LIVE PREVIEW
                _section(
                  title: 'Your Learning Preview',
                  subtitle: 'See how your preferences affect the display.',
                  icon: Icons.preview_rounded,
                  color: const Color(0xFFFFF1C9),
                  children: [_preview()],
                ),

                const SizedBox(height: 12),
                Center(
                  child: Text(
                    'Your comfort matters. Happy learning!',
                    textAlign: TextAlign.center,
                    style: AppText.caption.c(Fg.muted),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }
}
