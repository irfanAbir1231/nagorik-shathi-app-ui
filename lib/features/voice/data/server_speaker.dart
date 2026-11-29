import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

import '../../../core/network/api_result.dart';
import 'device_speaker.dart';
import 'voice_repository.dart';

/// Plays one clip at a time. Behind an interface so tests need no platform plugin.
abstract class AudioOutput {
  Future<void> play(Uint8List mp3, {required void Function() onDone});
  Future<void> stop();
}

class PlayerAudioOutput implements AudioOutput {
  AudioPlayer? _player;
  StreamSubscription<void>? _done;

  @override
  Future<void> play(Uint8List mp3, {required void Function() onDone}) async {
    final player = _player ??= AudioPlayer();
    await _done?.cancel();
    _done = player.onPlayerComplete.listen((_) => onDone());
    await player.play(BytesSource(mp3, mimeType: 'audio/mpeg'));
  }

  @override
  Future<void> stop() async {
    await _done?.cancel();
    await _player?.stop();
  }
}

/// Reads aloud in the server's voice (natural Bangla on every phone), and falls
/// back to the phone's own voice when the server has none or cannot be reached.
class ServerSpeaker implements Speaker {
  ServerSpeaker(this._repo, this._device, {AudioOutput? output}) : _output = output ?? PlayerAudioOutput();

  final VoiceRepository _repo;
  final Speaker _device;
  final AudioOutput _output;

  /// Every generated clip costs credits, so replaying one reuses it.
  final _clips = <String, Uint8List>{};
  static const _clipLimit = 10;

  bool? _serverVoice;

  /// Moves on with every [speak] and [stop], so a clip that arrives late is dropped.
  int _turn = 0;

  Future<bool> _hasServerVoice() async {
    if (_serverVoice case final known?) return known;
    final caps = await _repo.capabilities();
    if (caps case Ok<VoiceCapabilities>(:final data)) return _serverVoice = data.serverTts;
    return false; // Unknown for now: ask again next time.
  }

  @override
  Future<bool> canSpeak(String language) async =>
      await _hasServerVoice() || await _device.canSpeak(language);

  /// Returns once speech has started. Throws if no voice could say it.
  @override
  Future<void> speak(String text, String language, {required void Function() onDone}) async {
    await stop();
    final turn = _turn;
    if (await _hasServerVoice()) {
      final key = '$language:$text';
      var clip = _clips[key];
      if (clip == null) {
        final result = await _repo.speak(text, locale: language);
        if (result case Ok<Uint8List>(:final data)) {
          clip = _clips[key] = data;
          if (_clips.length > _clipLimit) _clips.remove(_clips.keys.first);
        }
      }
      if (turn != _turn) return; // Stopped, or something else was asked for.
      if (clip != null) return _output.play(clip, onDone: onDone);
    }
    if (!await _device.canSpeak(language)) throw StateError('No voice can read this');
    if (turn != _turn) return;
    await _device.speak(text, language, onDone: onDone);
  }

  @override
  Future<void> stop() async {
    _turn++;
    await _output.stop();
    await _device.stop();
  }
}
