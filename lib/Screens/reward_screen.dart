import 'package:flutter/material.dart';
import 'package:learnable/accessibility/accessible_widgets.dart';
import 'package:learnable/accessibility/profile_policies.dart';
import 'package:learnable/models/learning_models.dart';

/// Reward screen adapted to the user's accessibility profile.
///
/// - blind:      heading is a live region, so it is announced when the screen opens
/// - deaf:       vibration + visual badge; nothing relies on sound
/// - mute:       no voice needed; tap Continue
/// - colorBlind: each reward has an icon and text, not colour alone
/// - autistic:   no animation, no confetti; plain text describes what was earned
/// - adhd:       short bounce animation to keep the celebration rewarding
class RewardScreen extends StatefulWidget {
  const RewardScreen({
    super.key,
    required this.rewards,
    required this.policy,
    required this.onContinue,
    this.summary,
  });

  final List<Reward> rewards;
  final ProfilePolicy policy;
  final VoidCallback onContinue;

  /// Optional line such as "You got 4 of 5 questions right."
  final String? summary;

  @override
  State<RewardScreen> createState() => _RewardScreenState();
}

class _RewardScreenState extends State<RewardScreen> {
  ProfilePolicy get _p => widget.policy;

  @override
  void initState() {
    super.initState();
    if (widget.rewards.isNotEmpty) {
      AccessibleFeedback.success(_p);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = widget.rewards.length;
    final animate = _p.celebrationAnimation && !_p.reducedMotion;
    final headline = count == 0
        ? 'Lesson complete'
        : 'You earned $count new ${count == 1 ? 'reward' : 'rewards'}!';

    return Scaffold(
      appBar: AppBar(title: const Text('Reward')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Semantics(
              header: true,
              liveRegion: true,
              child: Text(headline, style: theme.textTheme.headlineMedium),
            ),
            if (widget.summary != null) ...[
              const SizedBox(height: 8),
              Text(widget.summary!),
            ],
            const SizedBox(height: 20),
            for (final r in widget.rewards) ...[
              _RewardCard(reward: r, policy: _p, animate: animate),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: AccessibleButton(
          label: 'Continue',
          icon: Icons.arrow_forward,
          policy: _p,
          onPressed: widget.onContinue,
        ),
      ),
    );
  }
}

class _RewardCard extends StatelessWidget {
  const _RewardCard({
    required this.reward,
    required this.policy,
    required this.animate,
  });

  final Reward reward;
  final ProfilePolicy policy;
  final bool animate;

  static IconData _iconFor(String key) => switch (key) {
        'star' => Icons.star,
        'trophy' => Icons.emoji_events,
        'streak' => Icons.local_fire_department,
        'book' => Icons.menu_book,
        _ => Icons.workspace_premium,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badge = TweenAnimationBuilder<double>(
      tween: Tween(begin: animate ? 0.6 : 1.0, end: 1.0),
      duration: animate ? const Duration(milliseconds: 600) : Duration.zero,
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Icon(
        _iconFor(reward.iconKey),
        size: 56,
        color: policy.palette.primary,
      ),
    );

    return Semantics(
      label: 'Reward: ${reward.title}. ${reward.description}',
      excludeSemantics: true,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              badge,
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(reward.title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(reward.description),
                    const SizedBox(height: 6),
                    Text('Earned', style: theme.textTheme.labelLarge),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
