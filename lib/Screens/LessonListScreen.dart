import 'package:flutter/material.dart';

import '../Models/subject.dart';
import '../Services/api_service.dart';
import '../Widgets/app_sizes.dart';
import '../Widgets/app_widgets.dart';
import '../Widgets/screen_shell.dart';
import 'LessonScreen.dart';

class LessonListScreen extends StatefulWidget {
  final Subject subject;
  final String chapterId;
  final String chapterTitle;

  const LessonListScreen({
    super.key,
    required this.subject,
    required this.chapterId,
    required this.chapterTitle,
  });

  @override
  State<LessonListScreen> createState() =>
      _LessonListScreenState();
}

class _LessonListScreenState
    extends State<LessonListScreen> {
  List<Map<String, dynamic>> _lessons = [];

  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadLessons();
  }

  Future<void> _loadLessons() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final lessons = await ApiService.getChapterLessons(
        widget.chapterId,
      );

      if (!mounted) return;

      setState(() {
        _lessons = lessons;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e is ApiException
            ? e.message
            : 'Unable to load lessons. Please try again.';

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
            title: widget.chapterTitle,
            subtitle:
            '${widget.subject.name} · Your learning journey',
          ),

          SizedBox(height: AppSpace.s16),

          _buildWelcomeCard(),

          SizedBox(height: AppSpace.s20),

          Row(
            children: [
              Expanded(
                child: Text(
                  'Your lessons',
                  style: AppText.heading.c(Fg.ink),
                ),
              ),

              if (!_isLoading && _error == null)
                Text(
                  '${_lessons.length} '
                      '${_lessons.length == 1 ? 'lesson' : 'lessons'}',
                  style: AppText.label.c(
                    widget.subject.accent,
                  ),
                ),
            ],
          ),

          SizedBox(height: AppSpace.s12),

          _buildLessonContent(),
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
        borderRadius: BorderRadius.circular(
          AppRadius.sheet,
        ),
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
                Text(
                  'Ready to learn?',
                  style: AppText.titleLg.c(Fg.ink),
                ),

                SizedBox(height: AppSpace.s8),

                Text(
                  'Every lesson is a new adventure. '
                      'Choose one and explore!',
                  style: AppText.body.c(Fg.ink),
                ),
              ],
            ),
          ),

          SizedBox(width: AppSpace.s8),

          Image.asset(
            'assets/pngs/independent_learner.png',
            width: Sz.w(115),
            height: Sz.w(140),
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

  Widget _buildLessonContent() {
    if (_isLoading) {
      return Padding(
        padding: EdgeInsets.all(AppSpace.s24),
        child: Column(
          children: [
            const CircularProgressIndicator(
              color: Fg.btn,
              semanticsLabel: 'Loading lessons',
            ),

            SizedBox(height: AppSpace.s12),

            Text(
              'Finding your lessons...',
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
              onPressed: _loadLessons,
            ),
          ],
        ),
      );
    }

    if (_lessons.isEmpty) {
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
              'More adventures are coming!',
              textAlign: TextAlign.center,
              style: AppText.heading.c(Fg.ink),
            ),

            SizedBox(height: AppSpace.s6),

            Text(
              'This chapter does not have any lessons yet.',
              textAlign: TextAlign.center,
              style: AppText.body.c(Fg.muted),
            ),

            SizedBox(height: AppSpace.s16),

            SecondaryButton(
              label: 'Refresh',
              icon: Icons.refresh_rounded,
              onPressed: _loadLessons,
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (int i = 0; i < _lessons.length; i++) ...[
          _buildLessonCard(_lessons[i], i),

          SizedBox(height: AppSpace.s12),
        ],
      ],
    );
  }

  Widget _buildLessonCard(
      Map<String, dynamic> lesson,
      int index,
      ) {
    final subject = widget.subject;

    final title =
        lesson['lesson_title']?.toString() ?? 'Lesson';

    final hasContent = lesson['has_content'] == true;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(
          AppRadius.card,
        ),

        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => LessonScreen(
                subject: widget.subject,
                lessonId: lesson['lesson_id'].toString(),
                lessonTitle: title,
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
                  Icons.menu_book_rounded,
                  color: subject.accent,
                  size: AppSize.iconXl,
                ),
              ),

              SizedBox(width: AppSpace.s12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lesson ${index + 1}',
                      style: AppText.captionBold.c(
                        subject.accent,
                      ),
                    ),

                    SizedBox(height: AppSpace.s4),

                    Text(
                      title,
                      style: AppText.heading.c(Fg.ink),
                    ),

                    SizedBox(height: AppSpace.s6),

                    Text(
                      hasContent
                          ? 'Ready to explore'
                          : 'Content coming soon',
                      style: AppText.caption.c(
                        Fg.muted,
                      ),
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