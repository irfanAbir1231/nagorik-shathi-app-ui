import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shebar_janala_app/core/network/api_result.dart';
import 'package:shebar_janala_app/core/providers.dart';
import 'package:shebar_janala_app/features/chat/data/chat_repository.dart';
import 'package:shebar_janala_app/core/ui/theme.dart';
import 'package:shebar_janala_app/features/chat/application/chat_controller.dart';
import 'package:shebar_janala_app/features/chat/domain/chat.dart';
import 'package:shebar_janala_app/features/chat/presentation/chat_screen.dart';
import 'package:shebar_janala_app/features/opportunities/domain/opportunity.dart';
import 'package:shebar_janala_app/features/voice/application/voice_providers.dart';
import 'package:shebar_janala_app/features/voice/data/device_speaker.dart';
import 'package:shebar_janala_app/l10n/generated/app_localizations.dart';

/// Holds a fixed conversation and records what is sent.
class FakeChat extends ChatController {
  FakeChat(this.initial);
  final ChatState initial;
  final sent = <String>[];

  @override
  ChatState build() => initial;

  @override
  Future<void> send(String text, {String? locale}) async => sent.add(text);

  /// The two steps of a real turn: the message goes out, then the reply lands.
  void turn(ChatMessage reply) {
    final mine = ChatMessage(id: 'q', role: ChatRole.user, text: 'q', createdAt: now, state: SendState.sending);
    state = state.copyWith(messages: [...state.messages, mine], sending: true);
    state = state.copyWith(
      messages: [...state.messages.take(state.messages.length - 1), mine.copyWith(state: SendState.sent), reply],
      sending: false,
    );
  }

  void load(ChatState other) => state = other;
}

class FakeSpeaker implements Speaker {
  final spoken = <String>[];
  var stops = 0;

  @override
  Future<bool> canSpeak(String language) async => true;

  @override
  Future<void> speak(String text, String language, {required void Function() onDone}) async => spoken.add(text);

  @override
  Future<void> stop() async => stops++;
}

class FakeReports implements ChatRepository {
  final reports = <(String, String)>[];

  @override
  Future<ApiResult<void>> report(ChatMessage message, String reason) async {
    reports.add((message.id, reason));
    return const Ok(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final now = DateTime.now();

final conversation = ChatState(conversationId: 'c1', messages: [
  ChatMessage(id: 'u1', role: ChatRole.user, text: 'I am a farmer', createdAt: now),
  ChatMessage(
    id: 'a1',
    role: ChatRole.assistant,
    text: 'Here is a programme for you.',
    createdAt: now,
    engine: 'simulated',
    opportunities: const [
      ChatOpportunity(
        slug: 'seed-support',
        title: Bilingual('Seed support', 'বীজ সহায়তা'),
        outcome: EligibilityOutcome.eligible,
        isUnverified: true,
        benefitAmount: 2000,
        benefitPeriod: 'one_time',
        nextStep: Bilingual('Visit the agriculture office', 'কৃষি অফিসে যান'),
      ),
    ],
  ),
  ChatMessage(id: 'local-1', role: ChatRole.user, text: 'And for my son?', createdAt: now, state: SendState.failed),
]);

Widget host(FakeChat chat, {Locale locale = const Locale('en'), FakeReports? reports, FakeSpeaker? speaker}) =>
    ProviderScope(
      overrides: [
        if (reports != null) chatRepositoryProvider.overrideWithValue(reports),
        chatControllerProvider.overrideWith(() => chat),
        canSpeakProvider.overrideWith((ref, language) async => speaker != null),
        if (speaker != null) speakerProvider.overrideWithValue(speaker),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const ChatScreen(),
      ),
    );

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher.views.first
      ..physicalSize = const Size(420, 1400)
      ..devicePixelRatio = 1;
  });
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first
    ..resetPhysicalSize()
    ..resetDevicePixelRatio());

  testWidgets('an empty chat shows suggestions; tapping one sends it', (tester) async {
    final chat = FakeChat(const ChatState());
    await tester.pumpWidget(host(chat));
    await tester.pumpAndSettle();

    expect(find.text('How can we help?'), findsOneWidget);
    expect(find.byTooltip('Speak'), findsOneWidget); // mic while the box is empty
    await tester.tap(find.text('I am a farmer. What support is there?'));
    expect(chat.sent, ['I am a farmer. What support is there?']);
  });

  testWidgets('the mic turns into send once there is text', (tester) async {
    final chat = FakeChat(const ChatState());
    await tester.pumpWidget(host(chat));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.pumpAndSettle();
    expect(find.byTooltip('Speak'), findsNothing);
    await tester.tap(find.byTooltip('Send'));
    expect(chat.sent, ['Hello']);
  });

  testWidgets('an assistant answer can be reported', (tester) async {
    final reports = FakeReports();
    await tester.pumpWidget(host(FakeChat(conversation), reports: reports));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Report this answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Offensive or harmful'));
    await tester.pumpAndSettle();

    expect(reports.reports, [('a1', 'offensive or harmful')]);
    expect(find.text('Thank you. A person will review this answer.'), findsOneWidget);
  });

  testWidgets('an answer with programmes shows only how many and their names', (tester) async {
    await tester.pumpWidget(host(FakeChat(conversation)));
    await tester.pumpAndSettle();

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('I found 1 service for you. It is:'), findsOneWidget);
    expect(find.text('Seed support'), findsOneWidget);
    // None of the details: they are on the programme's own page.
    expect(find.textContaining('Here is a programme'), findsNothing);
    expect(find.textContaining('2,000'), findsNothing);
    expect(find.textContaining('Visit the agriculture office'), findsNothing);
    expect(find.text('Not sent. Tap to try again.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a new reply is read aloud by itself', (tester) async {
    final chat = FakeChat(const ChatState());
    final speaker = FakeSpeaker();
    await tester.pumpWidget(host(chat, speaker: speaker));
    await tester.pumpAndSettle();

    chat.turn(ChatMessage(id: 'r', role: ChatRole.assistant, text: 'Here is **help**.', createdAt: now));
    await tester.pumpAndSettle();

    expect(speaker.spoken, ['Here is help.']);
    expect(find.byTooltip('Stop reading'), findsOneWidget);
  });

  testWidgets('opening an earlier conversation reads nothing', (tester) async {
    final chat = FakeChat(const ChatState());
    final speaker = FakeSpeaker();
    await tester.pumpWidget(host(chat, speaker: speaker));
    await tester.pumpAndSettle();

    chat.load(const ChatState(conversationId: 'old', sending: true));
    await tester.pump();
    chat.load(conversation);
    await tester.pumpAndSettle();

    expect(speaker.spoken, isEmpty);
  });

  testWidgets('asterisks are never shown', (tester) async {
    final chat = ChatState(conversationId: 'c', messages: [
      ChatMessage(id: 'a', role: ChatRole.assistant, text: 'See **Old Age Allowance** today.', createdAt: now),
    ]);
    await tester.pumpWidget(host(FakeChat(chat)));
    await tester.pumpAndSettle();
    expect(find.text('See Old Age Allowance today.'), findsOneWidget);
    expect(find.textContaining('**'), findsNothing);
  });

  testWidgets('a small phone with large Bangla text does not overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 1800);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(host(FakeChat(conversation), locale: const Locale('bn')));
    await tester.pumpAndSettle();
    expect(find.text('বীজ সহায়তা'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(host(FakeChat(const ChatState()), locale: const Locale('bn')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
