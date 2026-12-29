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
  });

  final TextSizeOption textSize;
  final bool boldText;
  final bool highContrast;

  double get textScale => textSize.scale;

  bool get isSeniorMode =>
      textSize == TextSizeOption.extraLarge && boldText && highContrast;

  DisplayPreferences copyWith({
    TextSizeOption? textSize,
    bool? boldText,
    bool? highContrast,
  }) => DisplayPreferences(
    textSize: textSize ?? this.textSize,
    boldText: boldText ?? this.boldText,
    highContrast: highContrast ?? this.highContrast,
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

  void setSeniorMode(bool enabled) {
    if (enabled) {
      state = const DisplayPreferences(
        textSize: TextSizeOption.extraLarge,
        boldText: true,
        highContrast: true,
      );
    } else {
      state = const DisplayPreferences();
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
