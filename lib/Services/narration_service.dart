import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../Models/learner_pref_extensions.dart';
import '../Widgets/app_theme_controller.dart';

/// Handles "Text Narration", "Captions" and the speech speed from "Reading Pace".
///
/// Call this from any lesson screen:
///   Narrator.instance.say('Welcome to your first lesson');
/// - Narration ON  -> the text is spoken aloud.
/// - Captions       -> shown via CaptionOverlay (Always / With sound / Off).
class Narrator {
  Narrator._();

  static final Narrator instance = Narrator._();

  final FlutterTts _tts = FlutterTts();
  bool _ready = false;
  Timer? _clearTimer;

  /// The caption currently on screen (null = hidden).
  final ValueNotifier<String?> caption = ValueNotifier<String?>(null);

  Future<void> _init() async {
    if (_ready) return;
    _ready = true;
    await _tts.setLanguage('en-US');
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    _tts.setCompletionHandler(_afterSpeech);
    _tts.setCancelHandler(() => _hideCaption(immediately: true));
    _tts.setErrorHandler((_) => _hideCaption(immediately: true));
  }

  Future<void> say(String text, {bool force = false}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final p = AppThemeController.instance.prefs;

    // Forced speech works even when normal narration is disabled.
    final speak = force || p.narration;

    final showCaption =
        p.captions == 'Always' || (p.captions == 'With sound' && speak);

    if (showCaption) {
      _setCaption(trimmed, spoken: speak);
    } else {
      _hideCaption(immediately: true);
    }

    if (!speak) return;

    await _init();
    await _tts.stop();
    await _tts.setSpeechRate(p.ttsRate);
    await _tts.speak(trimmed);
  }

  Future<void> stop() async {
    if (_ready) await _tts.stop();
    _hideCaption(immediately: true);
  }

  void _setCaption(String text, {required bool spoken}) {
    _clearTimer?.cancel();
    caption.value = text;
    if (!spoken) {
      // Nothing will tell us when it is "finished", so hide it after a while.
      final words = text.split(RegExp(r'\s+')).length;
      final p = AppThemeController.instance.prefs;
      _clearTimer = Timer(
        p.wordDelay * words + const Duration(seconds: 2),
        _hideCaption,
      );
    }
  }

  void _afterSpeech() {
    _clearTimer?.cancel();
    _clearTimer = Timer(const Duration(milliseconds: 1500), _hideCaption);
  }

  void _hideCaption({bool immediately = false}) {
    _clearTimer?.cancel();
    caption.value = null;
  }
}
