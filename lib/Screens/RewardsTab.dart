import 'package:flutter/material.dart';

import '../Services/api_service.dart';
import '../Widgets/app_sizes.dart';
import '../Widgets/screen_shell.dart';

class RewardsTab extends StatefulWidget {
  const RewardsTab({super.key});

  @override
  State<RewardsTab> createState() => _RewardsTabState();
}

class _RewardsTabState extends State<RewardsTab> {
  Map<String, dynamic>? _stats;
  bool _loading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadRewards();
  }

  Future<void> _loadRewards() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _hasError = false;
    });

    try {
      final data = await ApiService.getDashboardStats();

      if (!mounted) return;

      setState(() {
        _stats = data;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _hasError = true;
      });
    }
  }

  int _number(String key) {
    return (_stats?[key] as num?)?.toInt() ?? 0;
  }

  List<Map<String, dynamic>> get _achievements {
    final items = _stats?['achievements'];

    if (items is! List) return [];

    return items.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Map<String, dynamic>? get _nextMilestone {
    final item = _stats?['next_milestone'];

    if (item is Map) {
      return Map<String, dynamic>.from(item);
    }

    return null;
  }

  double _ratio(int current, int target) {
    if (target <= 0) return 0;

    return (current / target).clamp(0.0, 1.0).toDouble();
  }

  IconData _badgeIcon(String key) {
    switch (key) {
      case 'sailboat':
        return Icons.sailing_rounded;
      case 'star':
        return Icons.star_rounded;
      case 'brain':
        return Icons.psychology_rounded;
      case 'compass':
        return Icons.explore_rounded;
      case 'sparkles':
        return Icons.auto_awesome_rounded;
      case 'flame':
        return Icons.local_fire_department_rounded;
      case 'book':
        return Icons.menu_book_rounded;
      case 'trophy':
        return Icons.emoji_events_rounded;
      default:
        return Icons.workspace_premium_rounded;
    }
  }

  Color _badgeColor(String key) {
    switch (key) {
      case 'star':
      case 'sparkles':
      case 'trophy':
        return const Color(0xFF946200);
      case 'brain':
        return const Color(0xFF7954B3);
      case 'compass':
        return const Color(0xFF247D75);
      case 'flame':
        return const Color(0xFFB85D26);
      default:
        return Fg.blue;
    }
  }

  Widget _panel({required Widget child, Color? color}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Fg.border),
      ),
      child: child,
    );
  }

  Widget _heading(String title) {
    return Semantics(
      header: true,
      child: Text(title, style: AppText.titleLg.c(Fg.ink)),
    );
  }

  Widget _statTile(IconData icon, String label, String value, Color color) {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 10),
          Text(value, style: AppText.titleLg.c(Fg.ink)),
          const SizedBox(height: 4),
          Text(label, style: AppText.caption.c(Fg.muted)),
        ],
      ),
    );
  }

  Widget _starsCard() {
    return _panel(
      color: const Color(0xFFFFF1CD),
      child: Column(
        children: [
          const Icon(Icons.star_rounded, color: Color(0xFFB47A15), size: 64),
          const SizedBox(height: 8),
          Text(
            '${_number('total_stars')} stars',
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: Color(0xFF805300),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Your learning treasure',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF805300),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Earn 5 stars for each new lesson completed '
            'and 1 star for each different question '
            'you answer correctly.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF805300)),
          ),
        ],
      ),
    );
  }

  Widget _dailyChallenge() {
    final completed = _number('daily_quest_completed');
    final target = _number('daily_quest_target');
    final achieved = _stats?['daily_quest_achieved'] == true;

    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                achieved ? Icons.check_circle_rounded : Icons.flag_rounded,
                color: const Color(0xFF247D75),
                size: 30,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Daily learning challenge',
                  style: AppText.body.c(Fg.ink),
                ),
              ),
              Text('$completed/$target', style: AppText.body.c(Fg.ink)),
            ],
          ),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            value: _ratio(completed, target),
            minHeight: 10,
            borderRadius: BorderRadius.circular(10),
            color: const Color(0xFF247D75),
            backgroundColor: const Color(0xFFDCEFEA),
            semanticsLabel: 'Daily challenge progress',
            semanticsValue: '$completed of $target',
          ),
          const SizedBox(height: 12),
          Text(
            achieved
                ? 'Great job! Daily challenge completed.'
                : 'Complete lessons or attempt quiz questions '
                      'to reach your daily goal.',
            style: AppText.body.c(Fg.ink),
          ),
        ],
      ),
    );
  }

  Widget _achievementCard(Map<String, dynamic> achievement) {
    final unlocked = achievement['unlocked'] == true;
    final title = achievement['title']?.toString() ?? '';
    final description = achievement['description']?.toString() ?? '';

    final iconKey = achievement['icon']?.toString() ?? '';

    final progress = (achievement['progress'] as num?)?.toInt() ?? 0;

    final target = (achievement['target'] as num?)?.toInt() ?? 1;

    final color = unlocked ? _badgeColor(iconKey) : Fg.muted;

    return Semantics(
      container: true,
      label:
          '$title. $description '
          '${unlocked ? 'Unlocked' : 'Locked'}. '
          '$progress of $target.',
      excludeSemantics: true,
      child: _panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(_badgeIcon(iconKey), color: color, size: 30),
                ),
                const Spacer(),
                Icon(
                  unlocked
                      ? Icons.check_circle_rounded
                      : Icons.lock_outline_rounded,
                  color: unlocked ? const Color(0xFF37845A) : Fg.muted,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: AppText.body
                  .c(Fg.ink)
                  .copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(description, style: AppText.caption.c(Fg.muted)),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: _ratio(progress, target),
              minHeight: 7,
              borderRadius: BorderRadius.circular(10),
              color: color,
              backgroundColor: Fg.border,
            ),
            const SizedBox(height: 8),
            Text('$progress/$target', style: AppText.caption.c(Fg.ink)),
            const SizedBox(height: 4),
            Text(
              unlocked ? 'Unlocked' : 'Locked',
              style: AppText.caption
                  .c(color)
                  .copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _achievementGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;

        final columns = constraints.maxWidth < 310 || textScale > 1.3 ? 1 : 2;

        const spacing = 12.0;

        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final achievement in _achievements)
              SizedBox(width: width, child: _achievementCard(achievement)),
          ],
        );
      },
    );
  }

  Widget _milestoneCard() {
    final milestone = _nextMilestone;

    if (milestone == null) {
      return _panel(
        child: Column(
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              color: Color(0xFFB47A15),
              size: 48,
            ),
            const SizedBox(height: 12),
            Text(
              'All achievements unlocked!',
              textAlign: TextAlign.center,
              style: AppText.body.c(Fg.ink),
            ),
          ],
        ),
      );
    }

    final progress = (milestone['progress'] as num?)?.toInt() ?? 0;

    final target = (milestone['target'] as num?)?.toInt() ?? 1;

    final iconKey = milestone['icon']?.toString() ?? '';

    final color = _badgeColor(iconKey);

    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_badgeIcon(iconKey), color: color, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      milestone['title']?.toString() ?? '',
                      style: AppText.body
                          .c(Fg.ink)
                          .copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      milestone['description']?.toString() ?? '',
                      style: AppText.caption.c(Fg.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: _ratio(progress, target),
            minHeight: 9,
            borderRadius: BorderRadius.circular(10),
            color: color,
            backgroundColor: Fg.border,
            semanticsLabel: 'Next milestone progress',
            semanticsValue: '$progress of $target',
          ),
          const SizedBox(height: 8),
          Text(
            '$progress of $target completed',
            style: AppText.caption.c(Fg.muted),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Loading your rewards',
        ),
      );
    }

    if (_hasError || _stats == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, color: Fg.muted, size: 48),
              const SizedBox(height: 12),
              const Text(
                'Unable to load your rewards.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _loadRewards,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    final unlocked = _number('unlocked_count');
    final total = _number('total_achievements');

    return RefreshIndicator(
      onRefresh: _loadRewards,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(child: _heading('Your Rewards')),
              IconButton(
                tooltip: 'Refresh rewards',
                onPressed: _loadRewards,
                icon: Icon(Icons.refresh_rounded, color: Fg.blue),
              ),
            ],
          ),
          Text(
            'Every little step is a big achievement!',
            style: AppText.body.c(Fg.muted),
          ),
          const SizedBox(height: 20),

          _starsCard(),

          const SizedBox(height: 16),

          LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;

              final columns = constraints.maxWidth < 310 || textScale > 1.3
                  ? 1
                  : 2;

              final width =
                  (constraints.maxWidth - (columns - 1) * 12) / columns;

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: width,
                    child: _statTile(
                      Icons.local_fire_department_rounded,
                      'Current streak',
                      '${_number('streak_days')} days',
                      const Color(0xFFB85D26),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _statTile(
                      Icons.menu_book_rounded,
                      'Completed lessons',
                      '${_number('completed_lessons')}',
                      Fg.blue,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _statTile(
                      Icons.psychology_rounded,
                      'Correct answers',
                      '${_number('correct_questions')}',
                      const Color(0xFF7954B3),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _statTile(
                      Icons.emoji_events_rounded,
                      'Longest streak',
                      '${_number('longest_streak')} days',
                      const Color(0xFF946200),
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 24),
          _heading('Daily Challenge'),
          const SizedBox(height: 12),
          _dailyChallenge(),

          const SizedBox(height: 24),
          _heading('Achievement Badges'),
          const SizedBox(height: 6),

          Text(
            '$unlocked of $total badges unlocked',
            style: AppText.body.c(Fg.muted),
          ),

          const SizedBox(height: 10),

          LinearProgressIndicator(
            value: _ratio(unlocked, total),
            minHeight: 9,
            borderRadius: BorderRadius.circular(10),
            color: const Color(0xFF37845A),
            backgroundColor: Fg.border,
            semanticsLabel: 'Achievement collection',
            semanticsValue: '$unlocked of $total unlocked',
          ),

          const SizedBox(height: 16),

          _achievementGrid(),

          const SizedBox(height: 24),
          _heading('Next Milestone'),
          const SizedBox(height: 12),
          _milestoneCard(),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
