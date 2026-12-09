import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_result.dart';
import '../../../core/providers.dart';
import '../../auth/application/auth_controller.dart';
import '../data/device_speaker.dart';
import '../data/device_speech_input.dart';
import '../data/server_speaker.dart';
import '../data/server_speech_input.dart';
import '../data/voice_repository.dart';
import '../domain/speech_input.dart';

final voiceRepositoryProvider = Provider<VoiceRepository>((ref) => VoiceRepository(ref.watch(apiClientProvider)));

/// Picks the engine: server transcription when the backend has a speech provider
/// configured, otherwise the phone's own recogniser.
///
/// Only the server's answer is kept. When the question itself fails (offline,
/// a slow first response, a session being renewed) the phone's recogniser is
/// used for this press and the server is asked again on the next one, instead
/// of the whole app run being stuck on the fallback. It is also asked again
/// whenever the signed-in account changes.
final speechEngineProvider = FutureProvider<SpeechInput>((ref) async {
  ref.watch(authControllerProvider.select((a) => a.value?.id));
  final repo = ref.watch(voiceRepositoryProvider);
  final caps = await repo.capabilities();
  if (caps case Ok<VoiceCapabilities>(:final data)) {
    return data.serverStt ? ServerSpeechInput(repo) : DeviceSpeechInput();
  }
  _askAgainLater(ref, Duration.zero);
  return DeviceSpeechInput();
});

final speakerProvider = Provider<Speaker>(
  (ref) => ServerSpeaker(ref.watch(voiceRepositoryProvider), DeviceSpeaker()),
);

/// Whether a proper voice exists for [language]; decides if the speaker button shows.
///
/// A "no" may only mean the server could not be reached just then, so it is
/// checked again shortly rather than hiding the button until the app restarts.
final canSpeakProvider = FutureProvider.family<bool, String>((ref, language) async {
  ref.watch(authControllerProvider.select((a) => a.value?.id));
  final can = await ref.watch(speakerProvider).canSpeak(language);
  if (!can) _askAgainLater(ref, const Duration(seconds: 20));
  return can;
});

/// Drops a provider's answer after [delay], so the next read asks again.
void _askAgainLater(Ref ref, Duration delay) {
  final timer = Timer(delay, () {
    if (ref.mounted) ref.invalidateSelf();
  });
  ref.onDispose(timer.cancel);
}
