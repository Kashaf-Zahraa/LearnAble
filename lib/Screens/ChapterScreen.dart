import 'package:flutter/material.dart';

import '../Models/subject.dart';
import '../Services/api_service.dart';
import '../Widgets/app_sizes.dart';
import '../Widgets/app_widgets.dart';
import '../Widgets/screen_shell.dart';
import 'LessonListScreen.dart';

class ChapterScreen extends StatefulWidget {
  final Subject subject;

  const ChapterScreen({
    super.key,
    required this.subject,
  });

  @override
  State<ChapterScreen> createState() => _ChapterScreenState();
}

class _ChapterScreenState extends State<ChapterScreen> {
  List<Map<String, dynamic>> _chapters = [];

  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadChapters();
  }

  Future<void> _loadChapters() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final chapters = await ApiService.getSubjectChapters(
        widget.subject.id,
      );

      if (!mounted) return;

      setState(() {
        _chapters = chapters;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e is ApiException
            ? e.message
            : 'Unable to load chapters. Please try again.';

        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScreenShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHeader(
            title: '${widget.subject.name} Island',
            subtitle: 'Choose your next learning adventure.',
          ),

          SizedBox(height: AppSpace.s16),

          _buildWelcomeCard(),

          SizedBox(height: AppSpace.s20),

          Text(
            'Choose a chapter',
            style: AppText.heading.c(Fg.ink),
          ),

          SizedBox(height: AppSpace.s12),

          _buildChapterContent(),
        ],
      ),
    );
  }

  Widget _buildWelcomeCard() {
    final subject = widget.subject;

    return Container(
      padding: EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        color: subject.bg,
        borderRadius: BorderRadius.circular(AppRadius.sheet),
        border: Border.all(
          color: subject.accent.withValues(alpha: 0.20),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  subject.icon,
                  color: subject.accent,
                  size: AppSize.iconXl,
                ),

                SizedBox(height: AppSpace.s8),

                Text(
                  'Ready to explore?',
                  style: AppText.titleLg.c(Fg.ink),
                ),

                SizedBox(height: AppSpace.s6),

                Text(
                  'Discover new things, learn at your own pace, '
                      'and have fun along the way!',
                  style: AppText.body.c(Fg.ink),
                ),
              ],
            ),
          ),

          SizedBox(width: AppSpace.s8),

          Image.asset(
            'assets/pngs/welcome_child.png',
            width: Sz.w(120),
            height: Sz.w(150),
            fit: BoxFit.contain,
            excludeFromSemantics: true,
            errorBuilder: (_, error, stackTrace) {
              return LumiFace(
                size: Sz.w(90),
                color: Colors.white,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildChapterContent() {
    if (_isLoading) {
      return Padding(
        padding: EdgeInsets.all(AppSpace.s24),
        child: Column(
          children: [
            const CircularProgressIndicator(
              color: Fg.btn,
              semanticsLabel: 'Loading chapters',
            ),

            SizedBox(height: AppSpace.s12),

            Text(
              'Finding your chapters...',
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
            Icon(
              Icons.cloud_off_rounded,
              size: Sz.w(44),
              color: Fg.muted,
            ),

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
              onPressed: _loadChapters,
            ),
          ],
        ),
      );
    }

    if (_chapters.isEmpty) {
      return Container(
        padding: EdgeInsets.all(AppSpace.s20),
        decoration: Fg.cardDeco(),
        child: Column(
          children: [
            Image.asset(
              'assets/pngs/splash_lumi.png',
              height: Sz.w(100),
              fit: BoxFit.contain,
              excludeFromSemantics: true,
              errorBuilder: (_, error, stackTrace) {
                return LumiFace(size: Sz.w(80));
              },
            ),

            SizedBox(height: AppSpace.s12),

            Text(
              'New adventures are coming!',
              textAlign: TextAlign.center,
              style: AppText.heading.c(Fg.ink),
            ),

            SizedBox(height: AppSpace.s6),

            Text(
              'There are no chapters available for this '
                  'subject yet. Check back later.',
              textAlign: TextAlign.center,
              style: AppText.body.c(Fg.muted),
            ),

            SizedBox(height: AppSpace.s16),

            SecondaryButton(
              label: 'Refresh',
              icon: Icons.refresh_rounded,
              onPressed: _loadChapters,
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (int i = 0; i < _chapters.length; i++) ...[
          _buildChapterCard(_chapters[i], i),

          SizedBox(height: AppSpace.s12),
        ],
      ],
    );
  }

  Widget _buildChapterCard(
      Map<String, dynamic> chapter,
      int index,
      ) {
    final subject = widget.subject;

    final title =
        chapter['chapter_title']?.toString() ?? 'Chapter';

    final topic =
        chapter['topic_title']?.toString() ?? '';

    final course =
        chapter['course_title']?.toString() ?? '';

    final lessonCount =
        chapter['lesson_count'] as int? ?? 0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),

        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => LessonListScreen(
                subject: widget.subject,
                chapterId: chapter['chapter_id'].toString(),
                chapterTitle: title,
              ),
            ),
          );
        },

        child: Container(
          padding: EdgeInsets.all(AppSpace.s14),
          decoration: Fg.cardDeco(),

          child: Row(
            children: [
              Container(
                width: Sz.w(58),
                height: Sz.w(58),
                decoration: BoxDecoration(
                  color: subject.bg,
                  borderRadius: BorderRadius.circular(
                    AppRadius.card,
                  ),
                ),
                child: Icon(
                  subject.icon,
                  color: subject.accent,
                  size: AppSize.iconXl,
                ),
              ),

              SizedBox(width: AppSpace.s12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chapter ${index + 1}',
                      style: AppText.captionBold.c(
                        subject.accent,
                      ),
                    ),

                    SizedBox(height: AppSpace.s4),

                    Text(
                      title,
                      style: AppText.heading.c(Fg.ink),
                    ),

                    if (topic.isNotEmpty) ...[
                      SizedBox(height: AppSpace.s4),

                      Text(
                        topic,
                        style: AppText.body.c(Fg.muted),
                      ),
                    ],

                    if (course.isNotEmpty) ...[
                      SizedBox(height: AppSpace.s2),

                      Text(
                        course,
                        style: AppText.caption.c(Fg.muted),
                      ),
                    ],

                    SizedBox(height: AppSpace.s8),

                    Text(
                      '$lessonCount '
                          '${lessonCount == 1 ? 'lesson' : 'lessons'}',
                      style: AppText.label.c(subject.accent),
                    ),
                  ],
                ),
              ),

              Icon(
                Icons.chevron_right_rounded,
                color: Fg.blue,
                size: AppSize.iconXl,
              ),
            ],
          ),
        ),
      ),
    );
  }
}