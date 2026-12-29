import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colour roles that change between light and dark mode.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color bg;
  final Color card;
  final Color chip; // icon circles inside a card
  final Color control; // round buttons and fields on the page background
  final Color text;
  final Color sub;
  final Color line;
  final Color ink; // floating pills: nav bar, card button
  final Color button;
  final Color onButton;

  const AppColors({
    required this.bg,
    required this.card,
    required this.chip,
    required this.control,
    required this.text,
    required this.sub,
    required this.line,
    required this.ink,
    required this.button,
    required this.onButton,
  });

  static const light = AppColors(
    bg: Color(0xFFEFEFEF),
    card: Colors.white,
    chip: Color(0xFFF0F0F0),
    control: Colors.white,
    text: Color(0xFF0B0B0B),
    sub: Color(0xFF666666),
    line: Color(0xFFE6E6E6),
    ink: Colors.black,
    button: Colors.black,
    onButton: Colors.white,
  );

  static const dark = AppColors(
    bg: Colors.black,
    card: Color(0xFF161616),
    chip: Colors.black,
    control: Color(0xFF1C1C1C),
    text: Colors.white,
    sub: Color(0xFF9A9A9A),
    line: Color(0xFF272727),
    ink: Color(0xFF1C1C1C),
    button: Colors.white,
    onButton: Colors.black,
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      bg: mix(bg, other.bg),
      card: mix(card, other.card),
      chip: mix(chip, other.chip),
      control: mix(control, other.control),
      text: mix(text, other.text),
      sub: mix(sub, other.sub),
      line: mix(line, other.line),
      ink: mix(ink, other.ink),
      button: mix(button, other.button),
      onButton: mix(onButton, other.onButton),
    );
  }
}

extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}

class AppTheme {
  AppTheme._();

  static const Color purple = Color(0xFF9A3CD9);
  static const Color yellow = Color(0xFFFFD15F);
  static const Color success = Color(0xFF1E9E5A);
  static const Color danger = Color(0xFFD93A3A);

  /// Tests switch this off because they cannot download fonts.
  static bool useGoogleFonts = true;

  // Names still used by older screens that are no longer part of the app.
  static const Color bgDark = Colors.black;
  static const Color bgCard = Color(0xFF161616);
  static const Color surfaceDark = bgCard;
  static const Color primaryLime = purple;
  static const Color accentCyan = yellow;
  static const Color cardBorder = Color(0xFF272727);
  static const Color cardBorderLight = Color(0x339A3CD9);
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xFF9A9A9A);
  static const Color textMuted = Color(0xFF6B6B6B);
  static const Color errorRed = danger;
  static const Color successGreen = success;
  static const Color primary = purple;
  static const Color secondary = yellow;
  static const Color tertiary = bgCard;

  static ThemeData get lightTheme => _build(Brightness.light, AppColors.light);
  static ThemeData get darkTheme => _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness brightness, AppColors c) {
    final base = ThemeData(brightness: brightness, useMaterial3: true);
    var text = base.textTheme.apply(bodyColor: c.text, displayColor: c.text);
    if (useGoogleFonts) text = GoogleFonts.poppinsTextTheme(text);

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      extensions: [c],
      textTheme: text,
      colorScheme: ColorScheme.fromSeed(
        seedColor: purple,
        brightness: brightness,
        primary: purple,
        onPrimary: Colors.white,
        secondary: yellow,
        surface: c.card,
        onSurface: c.text,
        error: danger,
      ),
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: purple),
      textSelectionTheme: const TextSelectionThemeData(cursorColor: purple),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.chip,
        hintStyle: TextStyle(color: c.sub, fontSize: 14),
        prefixIconColor: c.sub,
        suffixIconColor: c.sub,
        errorMaxLines: 2,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: border(Colors.transparent),
        enabledBorder: border(Colors.transparent),
        focusedBorder: border(purple, 1.5),
        errorBorder: border(danger),
        focusedErrorBorder: border(danger, 1.5),
      ),
    );
  }
}
