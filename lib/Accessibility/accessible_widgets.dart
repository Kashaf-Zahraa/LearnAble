import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'profile_policies.dart';

/// Haptic and sound feedback only. Every feedback event must ALSO show
/// a visible icon and text (the screens do this), so no profile depends on sound.
class AccessibleFeedback {
  static Future<void> success(ProfilePolicy p) async {
    if (p.hapticFeedback) await HapticFeedback.mediumImpact();
    if (p.soundCues) await SystemSound.play(SystemSoundType.click);
  }

  static Future<void> error(ProfilePolicy p) async {
    if (p.hapticFeedback) await HapticFeedback.heavyImpact();
    if (p.soundCues) await SystemSound.play(SystemSoundType.alert);
  }
}

/// Button that respects the profile's minimum tap target and has a clear label.
class AccessibleButton extends StatelessWidget {
  const AccessibleButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.policy,
    this.icon,
    this.filled = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final ProfilePolicy policy;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon), const SizedBox(width: 8)],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    final button = filled
        ? FilledButton(onPressed: onPressed, child: content)
        : OutlinedButton(onPressed: onPressed, child: content);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: policy.minTapTarget,
          minWidth: policy.minTapTarget,
        ),
        child: button,
      ),
    );
  }
}

/// Correct / incorrect marker: icon + word, never colour alone.
class OutcomeLabel extends StatelessWidget {
  const OutcomeLabel({super.key, required this.correct, required this.policy});

  final bool correct;
  final ProfilePolicy policy;

  @override
  Widget build(BuildContext context) {
    final color = correct ? policy.palette.correct : policy.palette.incorrect;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(correct ? Icons.check_circle : Icons.cancel, color: color),
        const SizedBox(width: 8),
        Text(
          correct ? 'Correct' : 'Not quite',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ],
    );
  }
}

/// Transcript / caption box. Used for deaf profile and any audio with a transcript.
class CaptionBox extends StatelessWidget {
  const CaptionBox({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.onSurface.withOpacity(0.4)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Transcript', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          Text(text),
        ],
      ),
    );
  }
}
