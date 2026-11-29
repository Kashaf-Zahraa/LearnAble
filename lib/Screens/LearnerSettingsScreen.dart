
import 'package:flutter/material.dart';

import '../Widgets/app_theme_controller.dart';
import '../Models/learner_preferences.dart';
import '../Widgets/app_sizes.dart';
import '../Widgets/app_widgets.dart';

class LearnerSettingsScreen extends StatefulWidget {
  const LearnerSettingsScreen({super.key});

  @override
  State<LearnerSettingsScreen> createState() =>
      _LearnerSettingsScreenState();
}

class _LearnerSettingsScreenState
    extends State<LearnerSettingsScreen> {
  late LearnerPreferences _p;
  late String _appearanceMode;

  Color get _textColor =>
      Theme.of(context).colorScheme.onSurface;

  Color get _mutedColor =>
      Theme.of(context).colorScheme.onSurfaceVariant;

  Color get _surfaceColor =>
      Theme.of(context).colorScheme.surface;

  Color get _borderColor =>
      Theme.of(context).colorScheme.outlineVariant;

  @override
  void initState() {
    super.initState();
    _p = LearnerPreferences.current;
    _appearanceMode = AppThemeController.instance.modeLabel;
  }

  void _update(LearnerPreferences updated) {
    setState(() {
      _p = updated;
      LearnerPreferences.current = updated;
    });
  }

  void _reset() {
    _update(const LearnerPreferences());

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
      backgroundColor: _surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        final colors = Theme.of(sheetContext).colorScheme;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.titleLg.c(colors.onSurface),
                ),
                const SizedBox(height: 16),
                ...options.map(
                      (option) => Material(
                    color: Colors.transparent,
                    child: ListTile(
                      title: Text(
                        option,
                        style: TextStyle(
                          color: colors.onSurface,
                        ),
                      ),
                      trailing: option == current
                          ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.primary,
                      )
                          : null,
                      onTap: () =>
                          Navigator.pop(sheetContext, option),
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
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(AppRadius.sheet),
        border: Border.all(color: _borderColor),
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
                child: Icon(
                  icon,
                  color: AppColors.dark,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.body
                          .c(_textColor)
                          .copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: AppText.caption.c(_mutedColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: _borderColor),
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
          style: AppText.body
              .c(_textColor)
              .copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          description,
          style: AppText.caption.c(_mutedColor),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: AppText.body
                    .c(AppColors.primary)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              color: _mutedColor,
            ),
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
                      .c(_textColor)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: AppText.caption.c(_mutedColor),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: AppColors.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _preview() {
    final palette = PrefPalette.of(_p.contrast);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.bg,
        borderRadius: BorderRadius.circular(AppRadius.sheet),
        border: Border.all(
          color: palette.border,
          width: palette.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.visibility_rounded,
                color: palette.accent,
              ),
              const SizedBox(width: 8),
              Text(
                'Live Preview',
                style: TextStyle(
                  color: palette.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 16 * _p.textScale,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Hello, Learner!',
            style: TextStyle(
              color: palette.ink,
              fontWeight: FontWeight.bold,
              fontSize: 21 * _p.textScale,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Your learning experience is being personalized '
                'according to your preferences.',
            style: TextStyle(
              color: palette.muted,
              fontSize: 14 * _p.textScale,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: palette.accent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Start Learning',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14 * _p.textScale,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'My Settings',
            style: AppText.titleLg.c(_textColor),
          ),
          const SizedBox(height: 6),
          Text(
            'Make your learning experience comfortable for you.',
            style: AppText.body.c(_mutedColor),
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
                  style: AppText.caption.c(_mutedColor),
                ),
              ),
              TextButton.icon(
                onPressed: _reset,
                icon: const Icon(
                  Icons.restart_alt_rounded,
                  size: 18,
                ),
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
                value: _appearanceMode,
                onTap: () => _chooseOption(
                  title: 'App Theme',
                  current: _appearanceMode,
                  options: const [
                    'Light',
                    'Dark',
                    'System default',
                  ],
                  onSelected: (v) {
                    setState(() {
                      _appearanceMode = v;
                    });
                    AppThemeController.instance.setMode(v);
                  },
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
                  onSelected: (v) =>
                      _update(_p.copyWith(textSize: v)),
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
                  onSelected: (v) =>
                      _update(_p.copyWith(simplified: v)),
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
                  onSelected: (v) =>
                      _update(_p.copyWith(pace: v)),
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
                onChanged: (v) =>
                    _update(_p.copyWith(narration: v)),
              ),
              _optionRow(
                title: 'Captions',
                description: 'Control when captions are displayed.',
                value: _p.captions,
                onTap: () => _chooseOption(
                  title: 'Captions',
                  current: _p.captions,
                  options: LearnerPreferences.captionOptions,
                  onSelected: (v) =>
                      _update(_p.copyWith(captions: v)),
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
                title: 'Color Contrast',
                description: 'Choose the appearance that suits you.',
                value: _p.contrast,
                onTap: () => _chooseOption(
                  title: 'Color Contrast',
                  current: _p.contrast,
                  options: LearnerPreferences.contrasts,
                  onSelected: (v) =>
                      _update(_p.copyWith(contrast: v)),
                ),
              ),
              _switchRow(
                title: 'Reduced Motion',
                description: 'Reduce animations and movement.',
                value: _p.reducedMotion,
                onChanged: (v) =>
                    _update(_p.copyWith(reducedMotion: v)),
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
                  onSelected: (v) =>
                      _update(_p.copyWith(focusTimer: v)),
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
              style: AppText.caption.c(_mutedColor),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
