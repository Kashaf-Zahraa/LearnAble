import 'dart:async';

import 'package:flutter/material.dart';

import '../Models/learner_pref_extensions.dart';
import '../Services/focus_timer_service.dart';
import '../Services/narration_service.dart';
import 'app_sizes.dart';
import 'app_theme_controller.dart';
import 'screen_shell.dart';

/// Reading Pace: highlights the text word by word at the learner's pace.
/// Tap the text to replay. With Reduced Motion on, no highlight is animated.
class PacedText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  const PacedText(this.text, {super.key, this.style, this.textAlign});

  @override
  State<PacedText> createState() => _PacedTextState();
}

class _PacedTextState extends State<PacedText> {
  Timer? _timer;
  int _active = -1;
  late List<String> _words = _split(widget.text);

  static List<String> _split(String t) =>
      t.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

  @override
  void initState() {
    super.initState();
    _play();
  }

  @override
  void didUpdateWidget(PacedText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      _words = _split(widget.text);
      _play();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _play() {
    _timer?.cancel();
    if (AppMotion.reduced || _words.isEmpty) {
      _active = -1;
      return;
    }
    _active = 0;
    _schedule();
  }

  void _schedule() {
    _timer = Timer(AppThemeController.instance.prefs.wordDelay, () {
      if (!mounted) return;
      if (_active >= _words.length - 1) {
        setState(() => _active = -1);
        return;
      }
      setState(() => _active++);
      _schedule();
    });
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.style ?? AppText.body.c(Fg.ink).copyWith(height: 1.5);
    return Semantics(
      hint: 'Double tap to replay',
      child: GestureDetector(
        onTap: () => setState(_play),
        child: Text.rich(
          TextSpan(
            style: base,
            children: [
              for (var i = 0; i < _words.length; i++)
                TextSpan(
                  text: i < _words.length - 1 ? '${_words[i]} ' : _words[i],
                  style: i == _active
                      ? TextStyle(
                          backgroundColor: Fg.btn.withValues(alpha: 0.28),
                        )
                      : null,
                ),
            ],
          ),
          textAlign: widget.textAlign,
        ),
      ),
    );
  }
}

/// Simplified Text: shows the same instruction in the way the learner chose.
///   Off          -> [text]
///   Short        -> [shortText] (or the first sentence of [text])
///   Step-by-step -> numbered [steps] (or one step per sentence of [text])
class InstructionText extends StatelessWidget {
  final String text;
  final String? shortText;
  final List<String>? steps;
  final TextStyle? style;

  const InstructionText({
    super.key,
    required this.text,
    this.shortText,
    this.steps,
    this.style,
  });

  static List<String> _sentences(String t) => t
      .split(RegExp(r'(?<=[.!?])\s+'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppThemeController.instance,
      builder: (context, _) {
        final mode = AppThemeController.instance.prefs.simplified;
        final base = style ?? AppText.body.c(Fg.ink).copyWith(height: 1.5);

        switch (mode) {
          case 'Short':
            return Text(shortText ?? _sentences(text).first, style: base);
          case 'Step-by-step':
            final list = steps ?? _sentences(text);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < list.length; i++)
                  Padding(
                    padding: EdgeInsets.only(bottom: AppSpace.s6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: AppSize.chip * 0.65,
                          height: AppSize.chip * 0.65,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Fg.btn,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${i + 1}',
                            style: AppText.captionBold.c(Fg.onBtn),
                          ),
                        ),
                        SizedBox(width: AppSpace.s8),
                        Expanded(child: Text(list[i], style: base)),
                      ],
                    ),
                  ),
              ],
            );
          default:
            return Text(text, style: base);
        }
      },
    );
  }
}

/// Global caption bar (already added in main.dart). Shows what Narrator.say()
/// is saying when Captions = Always, or With sound + Narration on.
class CaptionOverlay extends StatelessWidget {
  const CaptionOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: Narrator.instance.caption,
      builder: (context, text, _) {
        return AnimatedSwitcher(
          duration: AppMotion.d(const Duration(milliseconds: 200)),
          child: text == null
              ? const SizedBox.shrink(key: ValueKey('no-caption'))
              : Material(
                  key: const ValueKey('caption'),
                  color: Colors.transparent,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.closed_caption_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            text,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }
}

/// Sign Language: place this on lessons.
///   Off             -> hidden
///   When available  -> shown only when [available] is true
///   Always          -> always shown (placeholder if there is no video)
/// Pass your video player as [video].
class SignLanguageView extends StatelessWidget {
  final bool available;
  final Widget? video;
  final double height;

  const SignLanguageView({
    super.key,
    this.available = false,
    this.video,
    this.height = 110,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppThemeController.instance,
      builder: (context, _) {
        final p = AppThemeController.instance.prefs;
        if (!p.showSign(available)) return const SizedBox.shrink();

        return Container(
          width: double.infinity,
          height: height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Fg.chipBg,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: Fg.border, width: Fg.borderWidth),
          ),
          child:
              video ??
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.sign_language_rounded,
                    size: AppSize.iconXl,
                    color: Fg.blue,
                  ),
                  SizedBox(height: AppSpace.s4),
                  Text(
                    'Sign language interpreter',
                    style: AppText.caption.c(Fg.muted),
                  ),
                ],
              ),
        );
      },
    );
  }
}

/// Focus Timer chip. Hidden when Focus Timer = Off.
/// Tap to start / stop the countdown.
class FocusTimerChip extends StatelessWidget {
  const FocusTimerChip({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        AppThemeController.instance,
        FocusTimer.instance,
      ]),
      builder: (context, _) {
        final minutes = AppThemeController.instance.prefs.focusMinutes;
        if (minutes == null) return const SizedBox.shrink();

        final timer = FocusTimer.instance;
        return Material(
          color: Fg.surface,
          shape: StadiumBorder(
            side: BorderSide(color: Fg.border, width: Fg.borderWidth),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: timer.running ? timer.stop : timer.start,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpace.s14,
                vertical: AppSpace.s10,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    timer.running
                        ? Icons.stop_circle_rounded
                        : Icons.timer_rounded,
                    size: AppSize.icon,
                    color: Fg.btn,
                  ),
                  SizedBox(width: AppSpace.s6),
                  Text(
                    timer.running ? timer.label : 'Start $minutes min focus',
                    style: AppText.chip.c(Fg.ink),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
