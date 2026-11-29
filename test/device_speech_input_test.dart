import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shebar_janala_app/features/voice/data/device_speech_input.dart';
import 'package:shebar_janala_app/features/voice/domain/speech_input.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

class MockStt extends Mock implements SpeechToText {}

void main() {
  late MockStt stt;
  late DeviceSpeechInput input;
  late SpeechErrorListener onError;
  SpeechResultListener? onResult;
  SpeechListenOptions? options;
  var autoStops = 0;

  setUpAll(() => registerFallbackValue(SpeechListenOptions()));

  setUp(() {
    autoStops = 0;
    stt = MockStt();
    input = DeviceSpeechInput(stt: stt);
    when(() => stt.initialize(onStatus: any(named: 'onStatus'), onError: any(named: 'onError'))).thenAnswer((i) async {
      onError = i.namedArguments[#onError] as SpeechErrorListener;
      return true;
    });
    when(() => stt.listen(onResult: any(named: 'onResult'), listenOptions: any(named: 'listenOptions')))
        .thenAnswer((i) async {
      onResult = i.namedArguments[#onResult] as SpeechResultListener?;
      options = i.namedArguments[#listenOptions] as SpeechListenOptions?;
    });
    when(() => stt.stop()).thenAnswer((_) async {});
  });

  Future<void> start(String locale) =>
      input.start(locale: locale, onPartial: (_) {}, onAutoStop: () => autoStops++);

  test('asks for Bangla directly, without depending on the offline language list', () async {
    await start('bn');
    expect(options?.localeId, 'bn-BD');
    verifyNever(() => stt.locales());

    onResult!(SpeechRecognitionResult.init([const SpeechRecognitionWords('বিধবা ভাতা', null, 0.9)], ResultType.finalResult));
    expect(await input.stop(), 'বিধবা ভাতা');
  });

  for (final (error, kind) in [
    ('error_language_unavailable', VoiceFailureKind.localeUnavailable),
    ('error_permission', VoiceFailureKind.permissionDenied),
    ('error_network', VoiceFailureKind.server),
    ('error_no_match', VoiceFailureKind.noSpeech),
  ]) {
    test('$error ends listening and is explained', () async {
      await start('bn');
      onError(SpeechRecognitionError(error, true));
      expect(autoStops, 1);
      await expectLater(input.stop(), throwsA(isA<VoiceFailure>().having((f) => f.kind, 'kind', kind)));
    });
  }
}
