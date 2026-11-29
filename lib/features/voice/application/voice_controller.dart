import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/speech_input.dart';
import 'voice_providers.dart';

enum VoiceStatus { idle, listening, transcribing }

class VoiceState {
  const VoiceState({
    this.status = VoiceStatus.idle,
    this.partial = '',
    this.failure,
    this.result,
    this.resultSeq = 0,
  });

  final VoiceStatus status;

  /// Interim text while listening (device engine only).
  final String partial;
  final VoiceFailure? failure;

  /// Latest transcript. [resultSeq] changes on every delivery, so the UI can
  /// react to a repeated identical phrase too.
  final String? result;
  final int resultSeq;

  VoiceState copyWith({
    VoiceStatus? status,
    String? partial,
    VoiceFailure? failure,
    bool clearFailure = false,
    String? result,
    int? resultSeq,
  }) =>
      VoiceState(
        status: status ?? this.status,
        partial: partial ?? this.partial,
        failure: clearFailure ? null : (failure ?? this.failure),
        result: result ?? this.result,
        resultSeq: resultSeq ?? this.resultSeq,
      );
}

/// Tap once to start listening, tap again to stop. A toggle, not press-and-hold:
/// holding a button for the length of a sentence is hard for the elderly and for
/// anyone with a tremor, and impossible one-handed on a small phone.
class VoiceController extends Notifier<VoiceState> {
  SpeechInput? _engine;

  @override
  VoiceState build() => const VoiceState();

  Future<void> toggle(String language) async {
    switch (state.status) {
      case VoiceStatus.transcribing:
        return;
      case VoiceStatus.listening:
        return _finish();
      case VoiceStatus.idle:
        return _begin(language);
    }
  }

  Future<void> _begin(String language) async {
    state = state.copyWith(status: VoiceStatus.listening, partial: '', clearFailure: true);
    try {
      // The microphone must not pick up the phone's own reading.
      if (ref.read(speakingProvider) != null) await ref.read(speakingProvider.notifier).stop();
      _engine = await ref.read(speechEngineProvider.future);
      await _engine!.start(
        locale: language,
        onPartial: (text) {
          if (state.status == VoiceStatus.listening) state = state.copyWith(partial: text);
        },
        onAutoStop: _finish,
      );
    } on VoiceFailure catch (f) {
      state = VoiceState(failure: f, result: state.result, resultSeq: state.resultSeq);
    } catch (_) {
      state = VoiceState(
        failure: const VoiceFailure(VoiceFailureKind.unavailable),
        result: state.result,
        resultSeq: state.resultSeq,
      );
    }
  }

  Future<void> _finish() async {
    // The engine can report its own end and the user can tap at the same moment.
    if (state.status != VoiceStatus.listening) return;
    state = state.copyWith(status: VoiceStatus.transcribing);
    try {
      final text = await _engine!.stop();
      state = VoiceState(result: text, resultSeq: state.resultSeq + 1);
    } on VoiceFailure catch (f) {
      state = VoiceState(failure: f, result: state.result, resultSeq: state.resultSeq);
    } catch (_) {
      state = VoiceState(
        failure: const VoiceFailure(VoiceFailureKind.unavailable),
        result: state.result,
        resultSeq: state.resultSeq,
      );
    }
  }

  Future<void> cancel() async {
    if (state.status == VoiceStatus.idle) return;
    await _engine?.cancel();
    state = VoiceState(result: state.result, resultSeq: state.resultSeq);
  }
}

final voiceControllerProvider = NotifierProvider<VoiceController, VoiceState>(VoiceController.new);

/// Which message is being read aloud, and whether its audio is still on the way.
typedef Speaking = ({String messageId, bool preparing});

/// Reading aloud, one message at a time.
class SpeakingController extends Notifier<Speaking?> {
  @override
  Speaking? build() => null;

  /// Whether something is being read, or about to be.
  bool get isReading => ref.mounted && state != null;

  /// Starts reading, or stops if this message is already being read. False if
  /// it could not be read.
  Future<bool> toggle({required String messageId, required String text, required String language}) async {
    if (state?.messageId == messageId) {
      await stop();
      return true;
    }
    final speaker = ref.read(speakerProvider);
    state = (messageId: messageId, preparing: true);
    var finished = false;
    try {
      await speaker.speak(text, language, onDone: () {
        finished = true;
        if (state?.messageId == messageId) state = null;
      });
    } catch (_) {
      if (state?.messageId != messageId) return true; // Given up on meanwhile.
      state = null;
      return false;
    }
    if (!finished && state?.messageId == messageId) state = (messageId: messageId, preparing: false);
    return true;
  }

  Future<void> stop() async {
    state = null;
    await ref.read(speakerProvider).stop();
  }
}

final speakingProvider = NotifierProvider<SpeakingController, Speaking?>(SpeakingController.new);
