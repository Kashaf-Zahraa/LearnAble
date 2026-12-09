import 'package:flutter/material.dart';

import '../Models/learner_profile.dart';
import '../Models/subject.dart';
import '../Services/api_service.dart';
import '../Widgets/available_subjects_builder.dart';
import '../Widgets/app_sizes.dart';
import '../Widgets/app_widgets.dart';
import '../Widgets/layout_helpers.dart';
import '../Widgets/screen_shell.dart';
import 'ChapterScreen.dart';

class ChildHomeTab extends StatefulWidget {
  final VoidCallback onOpenLibrary;

  const ChildHomeTab({super.key, required this.onOpenLibrary});

  @override
  State<ChildHomeTab> createState() => _ChildHomeTabState();
}

class _ChildHomeTabState extends State<ChildHomeTab> {
  Map<String, dynamic>? _stats;

  bool _loadingStats = true;
  String? _statsError;

  // =============================================================
  // INITIALIZATION
  // =============================================================

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  // =============================================================
  // FETCH REAL DASHBOARD STATISTICS
  // =============================================================

  Future<void> _loadStats() async {
    if (!mounted) return;

    setState(() {
      _loadingStats = true;
      _statsError = null;
    });

    try {
      final stats = await ApiService.getDashboardStats();

      if (!mounted) return;

      setState(() {
        _stats = stats;
        _loadingStats = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _stats = null;
        _loadingStats = false;
        _statsError = 'Unable to load your learning statistics.';
      });
    }
  }

  // =============================================================
  // STATISTIC VALUES
  // =============================================================

  String _statValue(String key) {
    if (_loadingStats) return '...';

    return _stats?[key]?.toString() ?? '—';
  }

  String get _dailyQuest {
    if (_loadingStats) return '...';

    final completed = _stats?['daily_quest_completed'];
    final target = _stats?['daily_quest_target'];

    if (completed == null || target == null) {
      return '—';
    }

    return '$completed/$target';
  }

  // =============================================================
  // GREETING
  // =============================================================

  String _greeting() {
    final h = DateTime.now().hour;

    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';

    return 'Good evening';
  }

  // =============================================================
  // SUBJECT NAVIGATION
  // =============================================================

  Future<void> _openSubject(Subject subject) async {
    if (subject.premium || !SubjectCatalog.selected.contains(subject.id)) {
      widget.onOpenLibrary();
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChapterScreen(subject: subject)),
    );

    if (!mounted) return;

    // Refresh statistics after returning from lessons or quizzes.
    await _loadStats();
  }

  // =============================================================
  // MAIN BUILD
  // =============================================================

  @override
  Widget build(BuildContext context) {
    return AvailableSubjectsBuilder(builder: _content);
  }

  Widget _content(BuildContext context) {
    final profile = LearnerProfile.current;

    final gradeSubjects = SubjectCatalog.forGrade;

    final picked = gradeSubjects
        .where((s) => SubjectCatalog.selected.contains(s.id))
        .toList();

    final subjects = picked.isEmpty ? gradeSubjects.take(4).toList() : picked;

    return TabScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ---------------- HEADER ----------------

          Row(
            children: [
              _avatar(profile),

              SizedBox(width: AppSpace.s10),

              Expanded(
                child: Text(
                  '${_greeting()}, ${profile.nickname}!',
                  style: AppText.title.c(Fg.ink),
                ),
              ),

              SizedBox(width: AppSpace.s8),

              const ToolsChip(),
            ],
          ),

          SizedBox(height: AppSpace.s4),

          Text(
            'Your boat is ready for today’s voyage.',
            style: AppText.body.c(Fg.muted),
          ),

          SizedBox(height: AppSpace.s14),

          // ---------------- DYNAMIC STATS ----------------
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.local_fire_department_rounded,
                    bg: const Color(0xFFFFF1C9),
                    fg: const Color(0xFFB47A15),
                    text: _statValue('streak_days'),
                    label: 'day streak',
                  ),
                ),

                SizedBox(width: AppSpace.s10),

                Expanded(
                  child: _StatCard(
                    icon: Icons.star_rounded,
                    bg: const Color(0xFFF2E9FF),
                    fg: const Color(0xFF8A5BD6),
                    text: _statValue('total_stars'),
                    label: 'stars',
                  ),
                ),

                SizedBox(width: AppSpace.s10),

                Expanded(
                  child: _StatCard(
                    icon: Icons.track_changes_rounded,
                    bg: const Color(0xFFE1F7F4),
                    fg: const Color(0xFF318B83),
                    text: _dailyQuest,
                    label: 'daily quest',
                  ),
                ),
              ],
            ),
          ),

          // ---------------- STATISTICS ERROR ----------------
          if (_statsError != null) ...[
            SizedBox(height: AppSpace.s8),

            Text(
              _statsError!,
              textAlign: TextAlign.center,
              style: AppText.caption.c(Fg.muted),
            ),

            TextButton.icon(
              onPressed: _loadStats,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],

          SizedBox(height: AppSpace.s14),

          // ---------------- LEARNING CARD ----------------
          Container(
            padding: EdgeInsets.all(AppSpace.s14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFE8EBFF), Color(0xFFF1E4FF)],
              ),
              borderRadius: BorderRadius.circular(AppRadius.sheet),
              border: Border.all(color: Fg.btn, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Fg.btn.withValues(alpha: 0.15),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    LumiFace(size: Sz.w(54), color: Colors.white),

                    SizedBox(width: AppSpace.s12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Continue your learning',
                            style: AppText.heading.c(Fg.ink),
                          ),

                          SizedBox(height: AppSpace.s4),

                          Text(
                            'Explore your subjects and discover '
                            'something new today.',
                            style: AppText.caption.c(Fg.muted),
                          ),

                          if (!_loadingStats &&
                              _stats?['completed_lessons'] != null) ...[
                            SizedBox(height: AppSpace.s8),

                            Text(
                              '${_stats!['completed_lessons']} '
                              'lessons completed',
                              style: AppText.label.c(Fg.blue),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),

                SizedBox(height: AppSpace.s14),

                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.button),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF5269D8).withValues(alpha: 0.20),
                        blurRadius: 14,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: PrimaryButton(
                    label: 'Explore lessons',
                    icon: Icons.navigation_outlined,
                    onPressed: widget.onOpenLibrary,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: AppSpace.s18),

          // ---------------- SUBJECT ISLANDS ----------------
          Row(
            children: [
              Expanded(
                child: Text(
                  'Your subject islands',
                  style: AppText.heading.c(Fg.ink),
                ),
              ),

              TextButton(
                onPressed: widget.onOpenLibrary,
                child: Text('See all', style: AppText.label.c(Fg.blue)),
              ),
            ],
          ),

          SizedBox(height: AppSpace.s6),

          twoColumnGrid([
            for (final s in subjects)
              _IslandCard(subject: s, onTap: () => _openSubject(s)),
          ]),

          SizedBox(height: AppSpace.s16),

          // ---------------- LUMI TIP ----------------
          Container(
            padding: EdgeInsets.all(AppSpace.s12),
            decoration: BoxDecoration(
              color: const Color(0xFFDDF5E7),
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: const Color(0xFF37845A).withValues(alpha: 0.12),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: Sz.w(38),
                  height: Sz.w(38),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lightbulb_outline_rounded,
                    size: AppSize.icon,
                    color: const Color(0xFF37845A),
                  ),
                ),

                SizedBox(width: AppSpace.s10),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Lumi’s tip',
                        style: AppText.label.c(const Color(0xFF37845A)),
                      ),

                      SizedBox(height: AppSpace.s2),

                      Text(
                        'Stretch for two minutes after each '
                        'journey. Your brain loves it!',
                        style: AppText.caption.c(const Color(0xFF55916D)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // LEARNER AVATAR
  // =============================================================

  Widget _avatar(LearnerProfile profile) {
    return Container(
      width: Sz.w(52),
      height: Sz.w(52),
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: Fg.btn, width: 2),
        boxShadow: [
          BoxShadow(
            color: Fg.btn.withValues(alpha: 0.18),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          profile.avatarPath,
          fit: BoxFit.cover,
          errorBuilder: (_, error, _) =>
              Icon(Icons.person_rounded, size: AppSize.iconLg, color: Fg.muted),
        ),
      ),
    );
  }
}

// =============================================================
// STAT CARD
// =============================================================

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final Color fg;
  final String text;
  final String label;

  const _StatCard({
    required this.icon,
    required this.bg,
    required this.fg,
    required this.text,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final valueStyle = TextStyle(
      fontSize: Sz.sp(22),
      height: 1.1,
      fontWeight: FontWeight.w800,
      color: Fg.ink,
    );

    return Container(
      constraints: BoxConstraints(minHeight: Sz.w(98)),
      padding: EdgeInsets.all(AppSpace.s12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: fg.withValues(alpha: 0.15)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: AppSize.iconLg, color: fg),

          SizedBox(height: AppSpace.s6),

          Text(text, style: valueStyle),

          SizedBox(height: AppSpace.s2),

          Text(label, style: AppText.caption.c(Fg.muted)),
        ],
      ),
    );
  }
}

// =============================================================
// ISLAND CARD
// =============================================================

class _IslandCard extends StatelessWidget {
  final Subject subject;
  final VoidCallback onTap;

  const _IslandCard({required this.subject, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          height: Sz.w(76),
          padding: EdgeInsets.all(AppSpace.s10),
          decoration: BoxDecoration(
            color: subject.bg,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: subject.accent.withValues(alpha: 0.15)),
          ),
          child: Row(
            children: [
              Container(
                width: Sz.w(40),
                height: Sz.w(40),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(
                  subject.icon,
                  size: AppSize.iconSm,
                  color: subject.accent,
                ),
              ),

              SizedBox(width: AppSpace.s8),

              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.label.c(Fg.ink),
                    ),

                    Text(
                      '${subject.journeys} journeys',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.c(Fg.muted),
                    ),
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
