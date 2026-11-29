import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shebar_janala_app/core/network/api_result.dart';
import 'package:shebar_janala_app/features/chat/domain/chat.dart';
import 'package:shebar_janala_app/features/chat/presentation/spoken_answer.dart';
import 'package:shebar_janala_app/features/opportunities/domain/opportunity.dart';
import 'package:shebar_janala_app/features/voice/data/device_speaker.dart';
import 'package:shebar_janala_app/features/voice/data/server_speaker.dart';
import 'package:shebar_janala_app/features/voice/data/voice_repository.dart';
import 'package:shebar_janala_app/l10n/generated/app_localizations.dart';

class MockRepo extends Mock implements VoiceRepository {}

class MockDevice extends Mock implements Speaker {}

class FakeOutput implements AudioOutput {
  final played = <Uint8List>[];

  @override
  Future<void> play(Uint8List mp3, {required void Function() onDone}) async => played.add(mp3);

  @override
  Future<void> stop() async {}
}

ChatMessage answer(List<String> titles, {String kind = 'recommendation', String text = 'Long answer text'}) => ChatMessage(
      id: 'a',
      role: ChatRole.assistant,
      text: text,
      kind: kind,
      createdAt: DateTime(2026),
      opportunities: [
        for (final t in titles)
          ChatOpportunity(slug: t, title: Bilingual(t, 'বাংলা $t'), outcome: EligibilityOutcome.unknown, isUnverified: false),
      ],
    );

void main() {
  group('what is read', () {
    test('says how many programmes, then only their names', () async {
      const locale = Locale('en');
      final l = await AppLocalizations.delegate.load(locale);
      expect(spokenAnswer(l, locale, answer(['Seed support', 'Crop loan'])),
          'I have got 2 programmes for you. They are: First, Seed support. Second, Crop loan.');
      expect(spokenAnswer(l, locale, answer(['Seed support'])),
          'I have got one programme for you. It is: First, Seed support.');
    });

    test('speaks Bangla, and keeps a question the assistant asks back', () async {
      const locale = Locale('bn');
      final l = await AppLocalizations.delegate.load(locale);
      expect(spokenAnswer(l, locale, answer(['X', 'Y'], kind: 'clarification', text: 'আপনার বয়স কত?')),
          'আমি আপনার জন্য দুটি কর্মসূচি পেয়েছি। সেগুলো হলো: প্রথমটি, বাংলা X। দ্বিতীয়টি, বাংলা Y। আপনার বয়স কত?');
    });

    test('reads the answer itself when there are no programmes', () async {
      const locale = Locale('en');
      final l = await AppLocalizations.delegate.load(locale);
      expect(spokenAnswer(l, locale, answer([], text: 'Hello')), 'Hello');
    });
  });

  group('which voice reads it', () {
    late MockRepo repo;
    late MockDevice device;
    late FakeOutput output;
    late ServerSpeaker speaker;
    final clip = Uint8List.fromList([1, 2, 3]);

    setUp(() {
      repo = MockRepo();
      device = MockDevice();
      output = FakeOutput();
      speaker = ServerSpeaker(repo, device, output: output);
      when(() => device.stop()).thenAnswer((_) async {});
      when(() => device.canSpeak(any())).thenAnswer((_) async => true);
      when(() => device.speak(any(), any(), onDone: any(named: 'onDone'))).thenAnswer((_) async {});
      when(() => repo.capabilities())
          .thenAnswer((_) async => const Ok(VoiceCapabilities(serverStt: true, serverTts: true)));
    });

    test('uses the server voice, and generates a clip only once', () async {
      when(() => repo.speak('hi', locale: 'bn')).thenAnswer((_) async => Ok(clip));
      await speaker.speak('hi', 'bn', onDone: () {});
      await speaker.speak('hi', 'bn', onDone: () {});
      expect(output.played, [clip, clip]);
      verify(() => repo.speak('hi', locale: 'bn')).called(1);
      verifyNever(() => device.speak(any(), any(), onDone: any(named: 'onDone')));
    });

    test('falls back to the phone when the server cannot', () async {
      when(() => repo.speak('hi', locale: 'bn'))
          .thenAnswer((_) async => const Err('AI_UNAVAILABLE', 'quota'));
      await speaker.speak('hi', 'bn', onDone: () {});
      verify(() => device.speak('hi', 'bn', onDone: any(named: 'onDone'))).called(1);
    });

    test('reports failure when no voice can read it', () async {
      when(() => repo.speak('hi', locale: 'bn')).thenAnswer((_) async => const Err('NETWORK', 'offline'));
      when(() => device.canSpeak('bn')).thenAnswer((_) async => false);
      await expectLater(speaker.speak('hi', 'bn', onDone: () {}), throwsStateError);
    });

    test('does not play a clip that arrives after stop', () async {
      when(() => repo.speak('hi', locale: 'bn')).thenAnswer((_) async {
        await speaker.stop();
        return Ok(clip);
      });
      await speaker.speak('hi', 'bn', onDone: () {});
      expect(output.played, isEmpty);
    });
  });
}
