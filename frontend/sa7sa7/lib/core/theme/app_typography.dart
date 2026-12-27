import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Typography scale from the SA7SA7 UI Kit (Figma), loaded via Google Fonts.
///
/// Change [fontFamilyName] to switch the font across the entire app.
abstract final class AppTypography {
  /// Single source of truth for the app's Google Font family name.
  static const String fontFamilyName = 'Inter';

  static String? get fontFamily => GoogleFonts.getFont(fontFamilyName).fontFamily;

  static TextStyle _style({
    required double fontSize,
    required double height,
    required FontWeight fontWeight,
    double letterSpacing = 0,
    Color color = AppColors.textPrimary,
  }) {
    return GoogleFonts.getFont(
      fontFamilyName,
      fontSize: fontSize,
      height: height,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  static TextStyle get headingH1 => _style(
        fontSize: 28,
        height: 36 / 28,
        fontWeight: FontWeight.w700,
      );

  static TextStyle get headingH2 => _style(
        fontSize: 22,
        height: 30 / 22,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get headingH3 => _style(
        fontSize: 18,
        height: 26 / 18,
        fontWeight: FontWeight.w700,
      );

  static TextStyle get titleLarge => _style(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get titleMedium => _style(
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w500,
      );

  static TextStyle get bodyLarge => _style(
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w400,
      );

  static TextStyle get bodyMedium => _style(
        fontSize: 12,
        height: 18 / 12,
        fontWeight: FontWeight.w400,
      );

  static TextStyle get bodySmall => _style(
        fontSize: 10,
        height: 14 / 10,
        fontWeight: FontWeight.w400,
      );

  static TextStyle get labelLarge => _style(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get labelMedium => _style(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
      );

  static TextStyle get labelSmall => _style(
        fontSize: 10,
        height: 14 / 10,
        fontWeight: FontWeight.w700,
      );

  static TextStyle get caption => _style(
        fontSize: 8,
        height: 12 / 8,
        fontWeight: FontWeight.w400,
      );

  static TextTheme get textTheme => GoogleFonts.getTextTheme(
        fontFamilyName,
        TextTheme(
          displaySmall: headingH1,
          headlineLarge: headingH1,
          headlineMedium: headingH2,
          headlineSmall: headingH3,
          titleLarge: titleLarge,
          titleMedium: titleMedium,
          titleSmall: labelLarge,
          bodyLarge: bodyLarge,
          bodyMedium: bodyMedium,
          bodySmall: bodySmall,
          labelLarge: labelLarge,
          labelMedium: labelMedium,
          labelSmall: labelSmall,
        ),
      );
}
