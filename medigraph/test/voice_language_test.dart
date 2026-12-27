import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medigraph/core/language.dart';
import 'package:medigraph/data/providers.dart';
import 'package:medigraph/features/ask/ask.dart';
import 'package:medigraph/features/voice/voice.dart';
import 'package:medigraph/widgets/language_selector.dart';

void main() {
  test('PCM recording has a valid WAV header', () {
    final wav = pcmToWav(Uint8List.fromList([1, 2, 3, 4]));
    expect(ascii.decode(wav.sublist(0, 4)), 'RIFF');
    expect(ascii.decode(wav.sublist(8, 12)), 'WAVE');
    expect(ByteData.sublistView(wav).getUint32(24, Endian.little), 16000);
    expect(ByteData.sublistView(wav).getUint32(40, Endian.little), 4);
  });

  test('Advice requests use the refusal state', () {
    expect(isAdviceRequest('What medicine should I take?'), isTrue);
    expect(isAdviceRequest('Show my hemoglobin result'), isFalse);
  });

  testWidgets('Language selection updates shared translations', (tester) async {
    final container = ProviderContainer(
      overrides: [supabaseClientProvider.overrideWithValue(null)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            locale: ref.watch(languageProvider),
            supportedLocales: const [Locale('en'), Locale('hi')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Builder(
              builder: (context) => Scaffold(
                body: Column(
                  children: [
                    Text(tr(context, 'Home')),
                    const LanguageSelector(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    container.read(languageProvider.notifier).select(const Locale('hi'));
    await tester.pump();
    await tester.pump();
    expect(find.text('होम'), findsOneWidget);
  });
}
