import 'package:flutter/material.dart';

import '../Models/subject.dart';
import '../Services/api_service.dart';
import '../Widgets/app_sizes.dart';
import '../Widgets/app_widgets.dart';
import '../Widgets/screen_shell.dart';
import 'QuizScreen.dart';
import 'AITutorScreen.dart';

class LessonScreen extends StatefulWidget {
  final Subject subject;
  final String lessonId;
  final String lessonTitle;

  const LessonScreen({
    super.key,
    required this.subject,
    required this.lessonId,
    required this.lessonTitle,
  });

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  Map<String, dynamic>? _lesson;

  final ScrollController _paragraphScroll = ScrollController();

  List<String> _parts = [];
  int _partIndex = 0;

  bool _isLoading = true;
  String? _error;

  // Lesson completion state.
  bool _isCompleting = false;
  bool _isCompleted = false;
  String? _completionError;
  String? _completionMessage;

  // =============================================================
  // INITIALIZATION
  // =============================================================

  @override
  void initState() {
    super.initState();
    _loadLesson();
  }

  @override
  void dispose() {
    _paragraphScroll.dispose();
    super.dispose();
  }

  // =============================================================
  // SPLIT LESSON INTO PARAGRAPHS
  // =============================================================

  List<String> _splitContent(String content) {
    return content
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .trim()
        .split(RegExp(r'\n[ \t]*\n+'))
        .map((part) => part.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((part) => part.isNotEmpty)
        .toList();
  }

  bool get _isLastPart => _parts.isNotEmpty && _partIndex == _parts.length - 1;

  // =============================================================
  // PARAGRAPH NAVIGATION
  // =============================================================

  void _changePart(int index) {
    if (_isCompleting) return;

    if (index < 0 || index >= _parts.length) return;

    setState(() {
      _partIndex = index;
      _completionError = null;
    });

    if (_paragraphScroll.hasClients) {
      _paragraphScroll.jumpTo(0);
    }
  }

  // =============================================================
  // LOAD LESSON FROM BACKEND
  // =============================================================

  Future<void> _loadLesson() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final lesson = await ApiService.getLesson(widget.lessonId);

      if (!mounted) return;

      setState(() {
        _lesson = lesson;

        _parts = _splitContent(lesson['content']?.toString() ?? '');

        _partIndex = 0;
        _isLoading = false;

        _isCompleted = lesson['is_completed'] == true;
        _completionError = null;
        _completionMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e is ApiException
            ? e.message
            : 'Unable to load this lesson. Please try again.';

        _isLoading = false;
      });
    }
  }

  // =============================================================
  // COMPLETE LESSON AND EARN STARS
  // =============================================================

  Future<void> _completeLesson() async {
    if (_isCompleting || _isCompleted || !_isLastPart || _parts.isEmpty) {
      return;
    }

    setState(() {
      _isCompleting = true;
      _completionError = null;
    });

    try {
      final result = await ApiService.completeLesson(widget.lessonId);

      if (!mounted) return;

      if (result['completed'] != true) {
        throw StateError('Lesson completion was not confirmed.');
      }

      final newlyCompleted = result['newly_completed'] == true;

      final starsEarned = (result['stars_earned'] as num?)?.toInt() ?? 0;

      final message = newlyCompleted
          ? 'Great job! You completed this lesson and earned '
                '$starsEarned stars!'
          : 'You have already completed this lesson.';

      setState(() {
        _isCompleted = true;
        _isCompleting = false;
        _completionMessage = message;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF37845A),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isCompleting = false;

        _completionError = e is ApiException
            ? e.message
            : 'Unable to complete this lesson. Please try again.';
      });
    }
  }

  // =============================================================
  // MAIN BUILD
  // =============================================================

  @override
  Widget build(BuildContext context) {
    final title = _lesson?['lesson_title']?.toString() ?? widget.lessonTitle;

    final chapter = _lesson?['chapter_title']?.toString() ?? '';

    return Scaffold(
      backgroundColor: Fg.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: EdgeInsets.all(AppSpace.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ---------------- HEADER ----------------

                  AppHeader(
                    title: title,
                    subtitle: chapter.isEmpty
                        ? widget.subject.name
                        : '${widget.subject.name} · $chapter',
                  ),

                  SizedBox(height: AppSpace.s12),

                  if (_isLoading || _error != null)
                    Expanded(
                      child: SingleChildScrollView(child: _buildLessonBody()),
                    )
                  else ...[
                    // ---------------- LESSON POSITION ----------------

                    if (_parts.isNotEmpty) ...[
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          'Part ${_partIndex + 1} of ${_parts.length}',
                          style: AppText.heading.c(Fg.ink),
                        ),
                      ),

                      SizedBox(height: AppSpace.s8),

                      LinearProgressIndicator(
                        value: (_partIndex + 1) / _parts.length,
                        color: widget.subject.accent,
                        backgroundColor: Fg.border,
                        semanticsLabel: 'Lesson position',
                      ),
                    ],

                    SizedBox(height: AppSpace.s12),

                    // ---------------- LESSON CONTENT ----------------
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _paragraphScroll,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_partIndex == 0 && _parts.isNotEmpty) ...[
                              _buildWelcomeCard(),

                              SizedBox(height: AppSpace.s12),
                            ],

                            _buildContentCard(
                              _parts.isEmpty ? '' : _parts[_partIndex],
                            ),

                            // Completion confirmation.
                            if (_isCompleted) ...[
                              SizedBox(height: AppSpace.s12),

                              _buildCompletionCard(),
                            ],

                            // Completion error.
                            if (_completionError != null) ...[
                              SizedBox(height: AppSpace.s12),

                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  _completionError!,
                                  textAlign: TextAlign.center,
                                  style: AppText.body.c(
                                    const Color(0xFFD45B70),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: AppSpace.s8),

                    // ---------------- QUIZ AND AI TUTOR ----------------
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed:
                                !_isCompleting &&
                                    _lesson?['quiz_available'] == true
                                ? () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => QuizScreen(
                                          subjectName: widget.subject.name,
                                          lessonId: widget.lessonId,
                                        ),
                                      ),
                                    );
                                  }
                                : null,
                            icon: const Icon(Icons.quiz_rounded),
                            label: const Text('Take Quiz'),
                          ),
                        ),

                        SizedBox(width: AppSpace.s8),

                        Expanded(
                          child: FilledButton.icon(
                            onPressed:
                                !_isCompleting &&
                                    _lesson?['ai_chat_available'] == true
                                ? () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => AITutorScreen(
                                          subject: widget.subject,
                                          lessonId: widget.lessonId,
                                          lessonTitle: title,
                                        ),
                                      ),
                                    );
                                  }
                                : null,
                            icon: const Icon(Icons.chat_bubble_outline_rounded),
                            label: const Text('Ask Lumi'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // =============================================================
  // WELCOME CARD
  // =============================================================

  Widget _buildWelcomeCard() {
    final subject = widget.subject;

    return Container(
      padding: EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        color: subject.bg,
        borderRadius: BorderRadius.circular(AppRadius.sheet),
        border: Border.all(color: subject.accent.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Let's discover!", style: AppText.titleLg.c(Fg.ink)),

                SizedBox(height: AppSpace.s8),

                Text(
                  'Read, explore and learn something new '
                  'today. Take your time!',
                  style: AppText.body.c(Fg.ink),
                ),
              ],
            ),
          ),

          SizedBox(width: AppSpace.s8),

          Image.asset(
            'assets/pngs/create_profile_child.png',
            width: Sz.w(115),
            height: Sz.w(140),
            fit: BoxFit.contain,
            excludeFromSemantics: true,
            errorBuilder: (_, error, stackTrace) {
              return LumiFace(size: Sz.w(90), color: Colors.white);
            },
          ),
        ],
      ),
    );
  }

  // =============================================================
  // LOADING AND ERROR STATES
  // =============================================================

  Widget _buildLessonBody() {
    if (_isLoading) {
      return Padding(
        padding: EdgeInsets.all(AppSpace.s24),
        child: Column(
          children: [
            CircularProgressIndicator(
              color: Fg.btn,
              semanticsLabel: 'Loading lesson',
            ),

            SizedBox(height: AppSpace.s12),

            Text(
              'Getting your lesson ready...',
              style: AppText.body.c(Fg.muted),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Container(
        padding: EdgeInsets.all(AppSpace.s16),
        decoration: Fg.cardDeco(),
        child: Column(
          children: [
            Icon(Icons.cloud_off_rounded, size: Sz.w(44), color: Fg.muted),

            SizedBox(height: AppSpace.s12),

            Text(
              _error!,
              textAlign: TextAlign.center,
              style: AppText.body.c(Fg.ink),
            ),

            SizedBox(height: AppSpace.s16),

            PrimaryButton(
              label: 'Try again',
              icon: Icons.refresh_rounded,
              onPressed: _loadLesson,
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  // =============================================================
  // LESSON CONTENT CARD
  // =============================================================

  Widget _buildContentCard(String content) {
    return Container(
      padding: EdgeInsets.all(AppSpace.s18),
      decoration: Fg.cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.menu_book_rounded,
                color: widget.subject.accent,
                size: AppSize.iconXl,
              ),

              SizedBox(width: AppSpace.s10),

              Expanded(
                child: Text("Today's lesson", style: AppText.heading.c(Fg.ink)),
              ),
            ],
          ),

          SizedBox(height: AppSpace.s14),

          Divider(color: Fg.border),

          SizedBox(height: AppSpace.s12),

          if (content.trim().isEmpty)
            Text(
              'The content for this lesson is coming soon.',
              style: AppText.body.c(Fg.muted),
            )
          else
            SelectableText(
              content,
              style: TextStyle(
                fontSize: Sz.sp(16),
                height: 1.7,
                color: Fg.ink,
                fontWeight: FontWeight.w400,
              ),
            ),

          // ---------------- PARAGRAPH NAVIGATION ----------------
          if (_parts.isNotEmpty) ...[
            SizedBox(height: AppSpace.s12),

            Divider(color: Fg.border),

            SizedBox(height: AppSpace.s8),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: _partIndex > 0 && !_isCompleting
                        ? () => _changePart(_partIndex - 1)
                        : null,
                    child: const Text('Previous', textAlign: TextAlign.center),
                  ),
                ),

                SizedBox(width: AppSpace.s12),

                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: _isCompleting
                        ? null
                        : !_isLastPart
                        ? () => _changePart(_partIndex + 1)
                        : _isCompleted
                        ? null
                        : _completeLesson,
                    child: _isCompleting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              semanticsLabel: 'Saving lesson completion',
                            ),
                          )
                        : Text(
                            !_isLastPart
                                ? 'Next'
                                : _isCompleted
                                ? 'Completed'
                                : 'Complete Lesson',
                            textAlign: TextAlign.center,
                          ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // =============================================================
  // LESSON COMPLETION CONFIRMATION CARD
  // =============================================================

  Widget _buildCompletionCard() {
    const successColor = Color(0xFF37845A);

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: EdgeInsets.all(AppSpace.s14),
        decoration: BoxDecoration(
          color: const Color(0xFFDDF5E7),
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: successColor.withValues(alpha: 0.20)),
        ),
        child: Row(
          children: [
            Container(
              width: Sz.w(44),
              height: Sz.w(44),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle_rounded,
                color: successColor,
                size: AppSize.iconLg,
              ),
            ),

            SizedBox(width: AppSpace.s12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lesson completed!',
                    style: AppText.heading.c(successColor),
                  ),

                  SizedBox(height: AppSpace.s4),

                  Text(
                    _completionMessage ??
                        'You have successfully completed this lesson.',
                    style: AppText.body.c(successColor),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
