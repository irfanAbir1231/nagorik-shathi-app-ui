import 'dart:async';

import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/network/api_result.dart';
import '../domain/speech_input.dart';

/// Uses the phone's own speech recogniser (Google on most Android devices).
///
/// Needs no server configuration, and reports partial text as the person
/// speaks.
///
/// The language is requested directly rather than checked against the plugin's
/// `locales()` list first: from Android 13 that list holds only the downloaded
/// offline packs, so it omits Bangla on phones whose recogniser handles Bangla
/// online, and it never answers on phones without offline recognition. A phone
/// that really cannot do the language says so when it is asked to listen.
class DeviceSpeechInput implements SpeechInput {
  DeviceSpeechInput({SpeechToText? stt}) : _stt = stt ?? SpeechToText();

  final SpeechToText _stt;
  bool _ready = false;
  String _text = '';
  String? _error;
  Completer<void>? _final;
  void Function()? _onAutoStop;
  bool _active = false;

  static const _localeIds = {'bn': 'bn-BD', 'en': 'en-US'};

  @override
  String get name => 'device';

  Future<void> _init() async {
    if (_ready) return;
    _ready = await _stt.initialize(
      onStatus: (status) {
        // 'done' also follows a manual stop; only an unprompted end is an auto-stop.
        if (status == 'done' || status == 'notListening') _ended();
      },
      onError: (e) {
        _error = e.errorMsg;
        if (e.permanent) _ended();
      },
    );
    if (!_ready) {
      // initialize() returns false both for a denied permission and for a
      // missing recogniser; the permission flag tells them apart.
      throw VoiceFailure(
        _stt.hasError && (_stt.lastError?.errorMsg == 'error_permission')
            ? VoiceFailureKind.permissionDenied
            : VoiceFailureKind.unavailable,
      );
    }
  }

  /// The recogniser stopped by itself: let the caller collect the outcome.
  void _ended() {
    if (!_active) return;
    _active = false;
    if (_error != null && !(_final?.isCompleted ?? true)) _final!.complete();
    _onAutoStop?.call();
  }

  @override
  Future<void> start({
    required String locale,
    required void Function(String partial) onPartial,
    required void Function() onAutoStop,
  }) async {
    await _init();
    _text = '';
    _error = null;
    _final = Completer<void>();
    _onAutoStop = onAutoStop;
    _active = true;

    await _stt.listen(
      onResult: (r) {
        _text = r.recognizedWords;
        onPartial(_text);
        if (r.finalResult && !(_final?.isCompleted ?? true)) _final!.complete();
      },
      listenOptions: SpeechListenOptions(
        localeId: _localeIds[locale] ?? locale,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 4),
        partialResults: true,
        listenMode: ListenMode.dictation,
        cancelOnError: true,
      ),
    );
  }

  @override
  Future<String> stop() async {
    _active = false;
    await _stt.stop();
    // The final result lands just after stop(); do not wait forever for it.
    await _final?.future.timeout(const Duration(milliseconds: 1500), onTimeout: () {});

    final text = _text.trim();
    if (text.isNotEmpty) return text;
    throw _failure(_error);
  }

  static VoiceFailure _failure(String? error) => switch (error) {
        'error_permission' => const VoiceFailure(VoiceFailureKind.permissionDenied),
        'error_language_not_supported' ||
        'error_language_unavailable' =>
          const VoiceFailure(VoiceFailureKind.localeUnavailable),
        'error_network' || 'error_network_timeout' => const VoiceFailure(
            VoiceFailureKind.server,
            err: Err<void>(ErrorCodes.network, 'Speech service unreachable'),
          ),
        null || 'error_no_match' || 'error_speech_timeout' => const VoiceFailure(VoiceFailureKind.noSpeech),
        _ => const VoiceFailure(VoiceFailureKind.unavailable),
      };

  @override
  Future<void> cancel() async {
    _active = false;
    await _stt.cancel();
  }
}
