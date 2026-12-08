import 'package:flutter_tts/flutter_tts.dart';

/// Single shared text-to-speech instance.
/// Add to pubspec.yaml:  flutter_tts: ^4.0.0  (check the latest version on pub.dev)
class TtsService {
  TtsService._();
  static final TtsService instance = TtsService._();

  final FlutterTts _tts = FlutterTts();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.45);
    _ready = true;
  }

  Future<void> speak(String text) async {
    await _init();
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> stop() => _tts.stop();
}
