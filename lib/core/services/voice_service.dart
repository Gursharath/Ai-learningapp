import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class VoiceService {
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;
  VoiceService._internal();

  late FlutterTts _tts;
  late stt.SpeechToText _stt;
  bool _ttsInitialized = false;
  bool _sttAvailable = false;
  bool _isListening = false;

  bool get isListening => _isListening;

  Future<void> initialize() async {
    try {
      _tts = FlutterTts();
      await _tts.setLanguage("en-US");
      await _tts.setPitch(1.0);
      await _tts.setSpeechRate(0.5);
      _ttsInitialized = true;
    } catch (e) {
      debugPrint('Failed to initialize TTS: $e');
    }

    try {
      _stt = stt.SpeechToText();
      _sttAvailable = await _stt.initialize(
        onError: (val) => debugPrint('STT Error: $val'),
        onStatus: (val) => debugPrint('STT Status: $val'),
      );
    } catch (e) {
      debugPrint('Failed to initialize STT: $e');
    }
  }

  // Text-To-Speech
  Future<void> speak(String text) async {
    if (!_ttsInitialized) {
      debugPrint('TTS not initialized. Text would be spoken: "$text"');
      return;
    }
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> stopSpeaking() async {
    if (!_ttsInitialized) return;
    await _tts.stop();
  }

  // Speech-To-Text
  Future<void> startListening({
    required Function(String) onResult,
    required VoidCallback onComplete,
  }) async {
    if (!_sttAvailable) {
      debugPrint('STT not available. Mocking text transcription...');
      _isListening = true;
      // Simulate listening and returning a sample student command
      await Future.delayed(const Duration(seconds: 3));
      if (_isListening) {
        onResult("Can you explain what an object oriented programming pattern is?");
        _isListening = false;
        onComplete();
      }
      return;
    }

    if (_isListening) return;

    _isListening = true;
    await _stt.listen(
      onResult: (result) {
        if (result.finalResult) {
          onResult(result.recognizedWords);
          _isListening = false;
          onComplete();
        }
      },
      listenFor: const Duration(seconds: 10),
      pauseFor: const Duration(seconds: 3),
    );
  }

  Future<void> stopListening() async {
    _isListening = false;
    if (!_sttAvailable) return;
    await _stt.stop();
  }
}
