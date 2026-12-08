import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../Services/api_service.dart';
import '../Services/auth_service.dart';
import '../Widgets/app_sizes.dart';
import '../Widgets/screen_shell.dart';
import 'WelcomeScreen.dart';

/// Shared, role-aware dashboard for parent and teacher accounts.
/// All displayed metrics come from the authenticated backend response.
class AdultDashboardScreen extends StatefulWidget {
  final String role;
  const AdultDashboardScreen({super.key, required this.role});

  @override
  State<AdultDashboardScreen> createState() => _AdultDashboardScreenState();
}

class _AdultDashboardScreenState extends State<AdultDashboardScreen> {
  late Future<Map<String, dynamic>> _overview;
  bool _creatingInvite = false;
  String? _inviteCode;
  String? _inviteExpiry;

  bool get _isTeacher => widget.role == 'teacher';
  String get _roleLabel => _isTeacher ? 'Teacher' : 'Parent';

  @override
  void initState() {
    super.initState();
    _overview = ApiService.getDashboardOverview();
  }

  Future<void> _refresh() async {
    final future = ApiService.getDashboardOverview();

    setState(() {
      _overview = future;
    });

    await future;
  }

  Future<void> _makeInvite() async {
    setState(() => _creatingInvite = true);
    try {
      final result = await ApiService.createLearnerInvite();
      if (!mounted) return;
      setState(() {
        _inviteCode = result['code']?.toString();
        _inviteExpiry = result['expires_at']?.toString();
      });
      if (_inviteCode != null) {
        await Clipboard.setData(ClipboardData(text: _inviteCode!));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Link code copied. Share it with the learner.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      _showError('Could not create a link code: $e');
    } finally {
      if (mounted) setState(() => _creatingInvite = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _logout() async {
    await AuthService().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Fg.bg,
      appBar: AppBar(
        backgroundColor: Fg.bg,
        elevation: 0,
        title: Text('LearnAble', style: AppText.title.c(Fg.ink)),
        actions: [
          IconButton(
            tooltip: 'Refresh dashboard',
            onPressed: _refresh,
            icon: Icon(Icons.refresh_rounded, color: Fg.blue),
          ),
          IconButton(
            tooltip: 'Log out',
            onPressed: _logout,
            icon: Icon(Icons.logout_rounded, color: Fg.blue),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSize.maxWidth),
            child: FutureBuilder<Map<String, dynamic>>(
              future: _overview,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _ErrorState(
                    message: snapshot.error.toString(),
                    onRetry: _refresh,
                  );
                }
                final data = snapshot.data ?? {};
                final learners = (data['learners'] as List? ?? [])
                    .whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList();
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      AppSpace.screenSide,
                      AppSpace.s12,
                      AppSpace.screenSide,
                      AppSpace.s36,
                    ),
                    children: [
                      _WelcomeCard(
                        role: _roleLabel,
                        name: (data['adult_name'] ?? 'there').toString(),
                        teacher: _isTeacher,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        _isTeacher ? 'Class overview' : 'Child overview',
                        style: AppText.heading.c(Fg.ink),
                      ),
                      const SizedBox(height: 10),
                      _MetricGrid(
                        children: [
                          _MetricTile(
                            icon: Icons.people_alt_rounded,
                            label: _isTeacher
                                ? 'Linked learners'
                                : 'Children linked',
                            value: '${data['linked_learner_count'] ?? 0}',
                            tint: const Color(0xFFE8EBFF),
                            accent: const Color(0xFF4B5FD8),
                          ),
                          _MetricTile(
                            icon: Icons.quiz_rounded,
                            label: 'Quiz attempts',
                            value: '${data['total_quiz_attempts'] ?? 0}',
                            tint: const Color(0xFFE4F5FF),
                            accent: const Color(0xFF1685B8),
                          ),
                          _MetricTile(
                            icon: Icons.track_changes_rounded,
                            label: 'Quiz accuracy',
                            value: data['overall_accuracy_percent'] == null
                                ? '—'
                                : '${data['overall_accuracy_percent']}%',
                            tint: const Color(0xFFE3F7EC),
                            accent: const Color(0xFF218653),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _isTeacher ? 'Your learners' : 'Your children',
                              style: AppText.heading.c(Fg.ink),
                            ),
                          ),
                          Text(
                            '${learners.length} linked',
                            style: AppText.caption.c(Fg.muted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (learners.isEmpty)
                        _EmptyLearnersCard(
                          teacher: _isTeacher,
                          onCreateInvite: _makeInvite,
                          loading: _creatingInvite,
                        )
                      else ...[
                        for (final learner in learners)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _LearnerCard(learner: learner),
                          ),
                        _InviteButton(
                          onPressed: _makeInvite,
                          loading: _creatingInvite,
                        ),
                      ],
                      if (_inviteCode != null) ...[
                        const SizedBox(height: 14),
                        _InviteCodeCard(
                          code: _inviteCode!,
                          expiry: _inviteExpiry,
                        ),
                      ],
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: cs.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Fg.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  color: Fg.blue,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'About these insights',
                                  style: AppText.subheading.c(Fg.ink),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Accuracy and response time are based on saved quiz answers. Lesson completion, full study duration and topic mastery are not yet recorded by the current backend, so they are not shown as statistics.',
                              style: AppText.caption.c(Fg.muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  final String role;
  final String name;
  final bool teacher;
  const _WelcomeCard({
    required this.role,
    required this.name,
    required this.teacher,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF4B5FD8), Color(0xFF7967D9), Color(0xFF8C83E8)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(
          color: Color(0x224B5FD8),
          blurRadius: 20,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, $name!',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                teacher
                    ? 'Support every learner, one step at a time.'
                    : 'Stay connected to your child’s learning journey.',
                style: const TextStyle(color: Colors.white, height: 1.35),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  '$role dashboard',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        const Icon(
          Icons.auto_awesome_rounded,
          color: Color(0xFFFFE18A),
          size: 54,
        ),
      ],
    ),
  );
}

class _MetricGrid extends StatelessWidget {
  final List<Widget> children;
  const _MetricGrid({required this.children});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final width = (c.maxWidth - 20) / 3;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: children
            .map((w) => SizedBox(width: width, child: w))
            .toList(),
      );
    },
  );
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color tint;
  final Color accent;
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.tint,
    required this.accent,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
    decoration: BoxDecoration(
      color: tint,
      borderRadius: BorderRadius.circular(17),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: accent, size: 21),
        const SizedBox(height: 9),
        Text(
          value,
          style: TextStyle(
            color: accent,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 2,
          style: TextStyle(
            color: accent.withValues(alpha: .9),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _LearnerCard extends StatelessWidget {
  final Map<String, dynamic> learner;
  const _LearnerCard({required this.learner});
  @override
  Widget build(BuildContext context) {
    final accuracy = learner['accuracy_percent'];
    final subjects = (learner['subjects'] as List? ?? [])
        .whereType<Map>()
        .toList();
    final seconds = (learner['quiz_response_seconds'] as num?)?.toInt() ?? 0;
    final duration = seconds < 60
        ? '${seconds}s'
        : '${(seconds / 60).round()} min';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: Fg.cardDeco().copyWith(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Color(0xFFE8EBFF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.face_rounded,
                  color: Color(0xFF4B5FD8),
                  size: 27,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (learner['name'] ?? 'Learner').toString(),
                      style: AppText.subheading.c(Fg.ink),
                    ),
                    Text(
                      [
                            learner['grade'],
                            learner['age'] == null
                                ? null
                                : 'Age ${learner['age']}',
                          ]
                          .where((e) => e != null && e.toString().isNotEmpty)
                          .join(' • '),
                      style: AppText.caption.c(Fg.muted),
                    ),
                  ],
                ),
              ),
              if (learner['accessibility_profile'] != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1ECFF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    learner['accessibility_profile'].toString(),
                    style: const TextStyle(
                      color: Color(0xFF7254B8),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              _SmallStat(
                label: 'Quiz attempts',
                value: '${learner['quiz_attempts'] ?? 0}',
              ),
              _SmallStat(
                label: 'Accuracy',
                value: accuracy == null ? '—' : '$accuracy%',
              ),
              _SmallStat(label: 'Quiz response time', value: duration),
            ],
          ),
          if (subjects.isNotEmpty) ...[
            const SizedBox(height: 13),
            Text('Selected subjects', style: AppText.captionBold.c(Fg.ink)),
            const SizedBox(height: 7),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: subjects
                  .map(
                    (s) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF4FF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${s['subject_name']} · ${s['accuracy'] == null ? 'No quiz data' : '${s['accuracy']}%'}',
                        style: const TextStyle(
                          color: Color(0xFF326A9A),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _SmallStat extends StatelessWidget {
  final String label;
  final String value;
  const _SmallStat({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: AppText.subheading.c(Fg.ink)),
        const SizedBox(height: 2),
        Text(label, maxLines: 2, style: AppText.caption.c(Fg.muted)),
      ],
    ),
  );
}

class _EmptyLearnersCard extends StatelessWidget {
  final bool teacher;
  final VoidCallback onCreateInvite;
  final bool loading;
  const _EmptyLearnersCard({
    required this.teacher,
    required this.onCreateInvite,
    required this.loading,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: Fg.cardDeco().copyWith(borderRadius: BorderRadius.circular(20)),
    child: Column(
      children: [
        const Icon(Icons.link_rounded, color: Color(0xFF6979DB), size: 38),
        const SizedBox(height: 9),
        Text(
          teacher ? 'No learners linked yet' : 'No children linked yet',
          style: AppText.subheading.c(Fg.ink),
        ),
        const SizedBox(height: 6),
        Text(
          'Create a one-time code and ask the learner to redeem it from their signed-in account.',
          textAlign: TextAlign.center,
          style: AppText.body.c(Fg.muted),
        ),
        const SizedBox(height: 14),
        _InviteButton(onPressed: onCreateInvite, loading: loading),
      ],
    ),
  );
}

class _InviteButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool loading;
  const _InviteButton({required this.onPressed, required this.loading});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: loading ? null : onPressed,
      icon: loading
          ? const SizedBox(
              width: 17,
              height: 17,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.add_link_rounded),
      label: const Text('Create learner link code'),
      style: OutlinedButton.styleFrom(
        foregroundColor: Fg.blue,
        side: BorderSide(color: Fg.blue.withValues(alpha: .35)),
        padding: const EdgeInsets.symmetric(vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}

class _InviteCodeCard extends StatelessWidget {
  final String code;
  final String? expiry;
  const _InviteCodeCard({required this.code, this.expiry});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF6DC),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFF2D98F)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'One-time learner code',
          style: TextStyle(
            color: Color(0xFF795B16),
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: SelectableText(
                code,
                style: const TextStyle(
                  color: Color(0xFF513D0D),
                  fontSize: 25,
                  letterSpacing: 3,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            IconButton(
              onPressed: () => Clipboard.setData(ClipboardData(text: code)),
              icon: const Icon(Icons.copy_rounded, color: Color(0xFF795B16)),
            ),
          ],
        ),
        const Text(
          'Share privately with the learner. It can be redeemed once and expires after 48 hours.',
          style: TextStyle(color: Color(0xFF795B16), fontSize: 12),
        ),
      ],
    ),
  );
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 42,
            color: Color(0xFF64748B),
          ),
          const SizedBox(height: 12),
          Text(
            'Could not load your dashboard',
            style: AppText.subheading.c(Fg.ink),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppText.caption.c(Fg.muted),
          ),
          const SizedBox(height: 14),
          ElevatedButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}
