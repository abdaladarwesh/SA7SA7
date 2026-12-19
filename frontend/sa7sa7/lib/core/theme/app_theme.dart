import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_tokens.dart';
import 'app_typography.dart';

/// Material [ThemeData] built from the SA7SA7 UI Kit (Figma).
abstract final class AppTheme {
  static ThemeData get light {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.actionPrimary,
      onPrimary: AppColors.textOnAction,
      primaryContainer: AppColors.green500,
      onPrimaryContainer: AppColors.purple900,
      secondary: AppColors.actionSecondary,
      onSecondary: AppColors.textOnAction,
      secondaryContainer: AppColors.bgAccent,
      onSecondaryContainer: AppColors.textOnAccent,
      tertiary: AppColors.accentPeach,
      onTertiary: AppColors.textPrimary,
      error: AppColors.statusError,
      onError: AppColors.cream50,
      surface: AppColors.bgSurface,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.borderDefault,
      outlineVariant: AppColors.neutral300,
      shadow: Color(0x3D2B2130),
      inverseSurface: AppColors.purple900,
      onInverseSurface: AppColors.cream100,
      inversePrimary: AppColors.purple300,
      surfaceContainerLowest: AppColors.bgSurface,
      surfaceContainerLow: AppColors.bgPage,
      surfaceContainer: AppColors.bgPage,
      surfaceContainerHigh: AppColors.purple100,
      surfaceContainerHighest: AppColors.bgMuted,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: AppTypography.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.bgPage,
      textTheme: AppTypography.textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bgPage,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.headingH3,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.actionPrimary,
          foregroundColor: AppColors.textOnAction,
          disabledBackgroundColor: AppColors.actionPrimary.withValues(alpha: 0.4),
          disabledForegroundColor: AppColors.textOnAction.withValues(alpha: 0.7),
          elevation: 0,
          textStyle: AppTypography.labelLarge,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.lg,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.borderLg,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.actionSecondary,
          foregroundColor: AppColors.textOnAction,
          disabledBackgroundColor: AppColors.actionSecondary.withValues(alpha: 0.4),
          disabledForegroundColor: AppColors.textOnAction.withValues(alpha: 0.7),
          textStyle: AppTypography.labelLarge,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.lg,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.borderLg,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          disabledForegroundColor: AppColors.textPrimary.withValues(alpha: 0.4),
          textStyle: AppTypography.labelLarge,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.lg,
          ),
          side: const BorderSide(
            color: AppColors.borderStrong,
            width: 2,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.borderLg,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.actionPrimary,
          textStyle: AppTypography.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.transparent,
        selectedColor: AppColors.bgAccent,
        disabledColor: AppColors.bgMuted,
        labelStyle: AppTypography.labelMedium.copyWith(
          color: AppColors.textPrimary,
        ),
        secondaryLabelStyle: AppTypography.labelMedium.copyWith(
          color: AppColors.textOnAccent,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        side: const BorderSide(
          color: AppColors.borderDefault,
          width: 1.5,
        ),
        shape: const StadiumBorder(),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.borderXs,
        ),
        side: const BorderSide(
          color: AppColors.borderStrong,
          width: 2,
        ),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.actionPrimary;
          }
          return Colors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll(AppColors.textOnAction),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(AppColors.bgSurface),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.actionPrimary;
          }
          return AppColors.bgMuted;
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bgSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        labelStyle: AppTypography.labelMedium.copyWith(
          color: AppColors.textPrimary,
        ),
        hintStyle: AppTypography.bodyLarge.copyWith(
          color: AppColors.textSecondary,
        ),
        helperStyle: AppTypography.bodySmall.copyWith(
          color: AppColors.textSecondary,
        ),
        errorStyle: AppTypography.bodySmall.copyWith(
          color: AppColors.statusError,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadius.borderMd,
          borderSide: BorderSide(
            color: AppColors.borderDefault,
            width: 1.5,
          ),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppRadius.borderMd,
          borderSide: BorderSide(
            color: AppColors.borderStrong,
            width: 2,
          ),
        ),
        errorBorder: const OutlineInputBorder(
          borderRadius: AppRadius.borderMd,
          borderSide: BorderSide(
            color: AppColors.statusError,
            width: 2,
          ),
        ),
        focusedErrorBorder: const OutlineInputBorder(
          borderRadius: AppRadius.borderMd,
          borderSide: BorderSide(
            color: AppColors.statusError,
            width: 2,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.borderMd,
          borderSide: BorderSide(
            color: AppColors.borderDefault.withValues(alpha: 0.4),
            width: 1.5,
          ),
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.bgSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderXl,
          side: BorderSide(
            color: AppColors.borderDefault,
            width: 2,
          ),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.actionSecondary,
        linearTrackColor: AppColors.progressTrack,
        linearMinHeight: 12,
        borderRadius: AppRadius.borderFull,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderDefault,
        thickness: 1,
        space: 1,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.actionPrimary,
        foregroundColor: AppColors.textOnAction,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderLg,
        ),
      ),
    );
  }
}
