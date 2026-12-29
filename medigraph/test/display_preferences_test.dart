import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medigraph/core/display_preferences.dart';
import 'package:medigraph/widgets/display_settings_card.dart';

void main() {
  test('DisplayPreferencesController toggles Senior-Friendly Mode and resets', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(displayPreferencesProvider.notifier);
    expect(container.read(displayPreferencesProvider).textScale, 1.0);
    expect(container.read(displayPreferencesProvider).isSeniorMode, isFalse);

    notifier.setDarkMode(true);
    expect(container.read(displayPreferencesProvider).darkMode, isTrue);

    notifier.setSeniorMode(true);
    final senior = container.read(displayPreferencesProvider);
    expect(senior.isSeniorMode, isTrue);
    expect(senior.darkMode, isTrue);
    expect(senior.textSize, TextSizeOption.extraLarge);
    expect(senior.boldText, isTrue);
    expect(senior.highContrast, isTrue);

    notifier.reset();
    final reset = container.read(displayPreferencesProvider);
    expect(reset.textSize, TextSizeOption.normal);
    expect(reset.boldText, isFalse);
    expect(reset.highContrast, isFalse);
    expect(reset.darkMode, isFalse);
  });

  testWidgets('DisplaySettingsCard updates text size and bold switches', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: DisplaySettingsCard()),
          ),
        ),
      ),
    );

    await tester.tap(find.text('A+ · Large'));
    await tester.pumpAndSettle();
    expect(
      container.read(displayPreferencesProvider).textSize,
      TextSizeOption.large,
    );

    await tester.tap(find.text('Bold text'));
    await tester.pumpAndSettle();
    expect(container.read(displayPreferencesProvider).boldText, isTrue);

    await tester.tap(find.text('Senior-Friendly Mode'));
    await tester.pumpAndSettle();
    expect(container.read(displayPreferencesProvider).isSeniorMode, isTrue);
  });
}
