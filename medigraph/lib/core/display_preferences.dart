import 'package:flutter_riverpod/flutter_riverpod.dart';

enum TextSizeOption {
  normal('Standard', 1.0),
  large('Large', 1.16),
  extraLarge('Extra large', 1.32);

  const TextSizeOption(this.label, this.scale);
  final String label;
  final double scale;
}

class DisplayPreferences {
  const DisplayPreferences({
    this.textSize = TextSizeOption.normal,
    this.boldText = false,
    this.highContrast = false,
    this.darkMode = false,
  });

  final TextSizeOption textSize;
  final bool boldText;
  final bool highContrast;
  final bool darkMode;

  double get textScale => textSize.scale;

  bool get isSeniorMode =>
      textSize == TextSizeOption.extraLarge && boldText && highContrast;

  DisplayPreferences copyWith({
    TextSizeOption? textSize,
    bool? boldText,
    bool? highContrast,
    bool? darkMode,
  }) => DisplayPreferences(
    textSize: textSize ?? this.textSize,
    boldText: boldText ?? this.boldText,
    highContrast: highContrast ?? this.highContrast,
    darkMode: darkMode ?? this.darkMode,
  );
}

class DisplayPreferencesController extends Notifier<DisplayPreferences> {
  @override
  DisplayPreferences build() => const DisplayPreferences();

  void setTextSize(TextSizeOption size) {
    state = state.copyWith(textSize: size);
  }

  void setBoldText(bool enabled) {
    state = state.copyWith(boldText: enabled);
  }

  void setHighContrast(bool enabled) {
    state = state.copyWith(highContrast: enabled);
  }

  void setDarkMode(bool enabled) {
    state = state.copyWith(darkMode: enabled);
  }

  void setSeniorMode(bool enabled) {
    if (enabled) {
      state = state.copyWith(
        textSize: TextSizeOption.extraLarge,
        boldText: true,
        highContrast: true,
      );
    } else {
      state = DisplayPreferences(darkMode: state.darkMode);
    }
  }

  void reset() {
    state = const DisplayPreferences();
  }
}

final displayPreferencesProvider =
    NotifierProvider<DisplayPreferencesController, DisplayPreferences>(
      DisplayPreferencesController.new,
    );
