import 'package:material_ui/material_ui.dart';

/// Color primitives and semantic tokens from the SA7SA7 UI Kit (Figma).
abstract final class AppColors {
  // ── Purple primitives ──────────────────────────────────────────────
  static const Color purple900 = Color(0xFF2B2230);
  static const Color purple700 = Color(0xFF5B3F8C);
  static const Color purple500 = Color(0xFF8C719B);
  static const Color purple400 = Color(0xFFA892AF);
  static const Color purple300 = Color(0xFFB5A1B8);
  static const Color purple100 = Color(0xFFD5C5CE);

  // ── Green primitives ───────────────────────────────────────────────
  static const Color green900 = Color(0xFF364034);
  static const Color green700 = Color(0xFF4C5A49);
  static const Color green600 = Color(0xFF535F4F);
  static const Color green500 = Color(0xFF8BA386);
  static const Color green300 = Color(0xFF969A8D);
  static const Color greenForest = Color(0xFF0A4D0F);

  // ── Accent & neutral primitives ────────────────────────────────────
  static const Color peach400 = Color(0xFFF6BD99);
  static const Color cream100 = Color(0xFFF9EFE7);
  static const Color cream50 = Color(0xFFFFF8F2);
  static const Color blue400 = Color(0xFF697BC2);
  static const Color blue900 = Color(0xFF000679);
  static const Color neutral700 = Color(0xFF404040);
  static const Color neutral300 = Color(0xFFBBB3AD);
  static const Color neutral200 = Color(0xFFD9D9D9);

  // ── Semantic tokens ────────────────────────────────────────────────
  static const Color bgPage = cream100;
  static const Color bgSurface = cream50;
  static const Color bgAccent = purple400;
  static const Color bgMuted = neutral200;

  static const Color textPrimary = purple900;
  static const Color textSecondary = green700;
  static const Color textOnAction = cream100;
  static const Color textOnAccent = purple900;

  static const Color borderDefault = purple500;
  static const Color borderStrong = green700;

  static const Color actionPrimary = green700;
  static const Color actionSecondary = purple500;
  static const Color accentPeach = peach400;

  static const Color statusSuccess = green500;
  static const Color statusInfo = blue400;
  static const Color statusError = Color(0xFFCC424D);

  static const Color progressTrack = neutral200;
}
