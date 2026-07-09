/// Batch 11 — Stub voice command service for tests.
///
/// No platform dependencies. Tests can pre-queue recognition results
/// and assert on TTS output.
library;

import 'dart:async';
import 'voice_command_service.dart';

class StubVoiceCommandService implements IVoiceCommandService {
  VoiceServiceState _state = VoiceServiceState.idle;
  final StreamController<VoiceServiceState> _stateController =
      StreamController<VoiceServiceState>.broadcast();
  final StreamController<SpeechRecognitionResult> _recognitionController =
      StreamController<SpeechRecognitionResult>.broadcast();

  /// Queue of recognition results to emit when [startListening] is
  /// called. Tests add items here via [queueRecognition].
  final List<SpeechRecognitionResult> _queuedResults = [];

  /// All TTS texts spoken via [speak]. Tests assert on these.
  final List<String> spokenTexts = [];

  /// If `true`, [startListening] throws [VoiceUnavailableException].
  bool simulateUnavailable = false;

  /// If `true`, [startListening] throws [VoicePermissionDeniedException].
  bool simulatePermissionDenied = false;

  @override
  VoiceServiceState get state => _state;

  @override
  Stream<VoiceServiceState> get stateStream => _stateController.stream;

  @override
  Stream<SpeechRecognitionResult> get recognitionStream =>
      _recognitionController.stream;

  @override
  Future<bool> get isAvailable async => !simulateUnavailable;

  @override
  Future<void> startListening({String locale = 'uk-UA'}) async {
    if (simulateUnavailable) {
      throw const VoiceUnavailableException('stub: simulateUnavailable');
    }
    if (simulatePermissionDenied) {
      throw const VoicePermissionDeniedException();
    }
    _setState(VoiceServiceState.listening);

    // Emit queued results with a tiny delay to simulate real recognition.
    for (final result in _queuedResults) {
      await Future.delayed(const Duration(milliseconds: 10));
      _recognitionController.add(result);
    }
    _queuedResults.clear();

    _setState(VoiceServiceState.idle);
  }

  @override
  Future<void> stopListening() async {
    _setState(VoiceServiceState.idle);
  }

  @override
  Future<void> speak(String text, {String locale = 'uk-UA'}) async {
    _setState(VoiceServiceState.speaking);
    spokenTexts.add(text);
    await Future.delayed(const Duration(milliseconds: 5));
    _setState(VoiceServiceState.idle);
  }

  @override
  Future<void> stopSpeaking() async {
    _setState(VoiceServiceState.idle);
  }

  @override
  Future<void> dispose() async {
    await _stateController.close();
    await _recognitionController.close();
  }

  /// Test helper: queue a recognition result to be emitted on next
  /// [startListening] call.
  void queueRecognition(String text, {double confidence = 1.0}) {
    _queuedResults.add(SpeechRecognitionResult(
      text: text,
      confidence: confidence,
      isFinal: true,
    ));
  }

  void _setState(VoiceServiceState newState) {
    _state = newState;
    _stateController.add(newState);
  }
}
