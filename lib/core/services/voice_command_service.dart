/// Batch 11 — Voice command service.
///
/// Abstract contract for speech recognition + text-to-speech.
/// Implementations:
///   - [FlutterVoiceCommandService] (production, uses speech_to_text + flutter_tts)
///   - [StubVoiceCommandService] (tests, returns canned responses)
///
/// Privacy:
///   - speech_to_text processes audio on-device (Android 11+) or via
///     Apple Speech framework (iOS). Audio never leaves the device
///     except where the OS itself handles it (iOS may use cloud
///     recognition; user consents at OS level).
///   - flutter_tts synthesizes speech entirely on-device.
///   - No audio is stored, logged, or transmitted by this app.
library;

/// State of the voice command service.
enum VoiceServiceState {
  /// Not listening, not speaking. Idle.
  idle,

  /// Microphone is active, recognizing speech.
  listening,

  /// Speaking a response via TTS.
  speaking,

  /// Speech recognition unavailable on this device/platform.
  unavailable,

  /// Permission denied (microphone).
  permissionDenied,
}

/// Result of a speech recognition attempt.
class SpeechRecognitionResult {
  /// Best recognized text (empty if recognition failed).
  final String text;

  /// Confidence 0.0..1.0 (1.0 = very confident). May be 0 if the
  /// platform doesn't provide confidence.
  final double confidence;

  /// True if this is a final result (not partial).
  final bool isFinal;

  const SpeechRecognitionResult({
    required this.text,
    this.confidence = 0,
    this.isFinal = true,
  });
}

/// Abstract contract — pure Dart, no platform imports.
abstract class IVoiceCommandService {
  /// Current state of the service.
  VoiceServiceState get state;

  /// Stream of state changes (idle → listening → idle, etc.).
  Stream<VoiceServiceState> get stateStream;

  /// Stream of partial/final recognition results.
  Stream<SpeechRecognitionResult> get recognitionStream;

  /// Whether speech recognition is available on this device.
  Future<bool> get isAvailable;

  /// Start listening for a single command. Emits partial results on
  /// [recognitionStream], then a final result, then stops.
  ///
  /// Throws [VoicePermissionDeniedException] if microphone permission
  /// is not granted.
  Future<void> startListening({String locale = 'uk-UA'});

  /// Stop listening immediately. The last partial result (if any)
  /// is emitted as a final result.
  Future<void> stopListening();

  /// Speak [text] via TTS. Returns when speech completes.
  ///
  /// Falls back to English if Ukrainian voice is unavailable.
  Future<void> speak(String text, {String locale = 'uk-UA'});

  /// Stop any ongoing TTS playback.
  Future<void> stopSpeaking();

  /// Release resources (microphone, TTS engine).
  Future<void> dispose();
}

/// Thrown when microphone permission is not granted.
class VoicePermissionDeniedException implements Exception {
  const VoicePermissionDeniedException();
  @override
  String toString() =>
      'VoicePermissionDeniedException: microphone access denied';
}

/// Thrown when speech recognition is not available (e.g. web platform,
/// or device without speech services).
class VoiceUnavailableException implements Exception {
  final String reason;
  const VoiceUnavailableException(this.reason);
  @override
  String toString() => 'VoiceUnavailableException: $reason';
}
