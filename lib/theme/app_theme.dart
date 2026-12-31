import 'package:classic_15_puzzle/theme/app_colors.dart';
import 'package:classic_15_puzzle/theme/app_radii.dart';
import 'package:classic_15_puzzle/theme/app_typography.dart';
import 'package:flutter/material.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final baseScheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: brightness,
      surface: isDark ? AppColors.darkSurface : AppColors.lightSurface,
    );

    final colorScheme = baseScheme.copyWith(
      primary: isDark ? const Color(0xFFE58C43) : AppColors.seed,
      onPrimary: Colors.white,
      surface: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      surfaceContainerLowest:
          isDark ? const Color(0xFF100E0C) : AppColors.lightCard,
      surfaceContainerLow:
          isDark ? const Color(0xFF1B1715) : const Color(0xFFF6F0E8),
      surfaceContainer: isDark ? AppColors.darkCard : AppColors.lightCard,
      surfaceContainerHigh:
          isDark ? AppColors.darkCardMuted : AppColors.lightCardMuted,
      surfaceContainerHighest:
          isDark ? const Color(0xFF332B26) : const Color(0xFFEAE0D4),
      outlineVariant: isDark ? AppColors.darkBorder : AppColors.lightBorder,
    );

    final theme = ThemeData(
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      useMaterial3: true,
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? AppColors.darkCard : AppColors.lightCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        elevation: 8,
      ),
      cardTheme: CardThemeData(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
      ),
    );

    return theme.copyWith(
      textTheme: theme.textTheme.apply(fontFamily: AppTypography.fontFamily),
    );
  }

  /// iOS keeps crisp hairline borders with clean minimal elevation.
  static ThemeData applyPlatformDecor(ThemeData theme, {required bool isIOS}) {
    return theme.copyWith(
      dialogTheme: theme.dialogTheme.copyWith(
        elevation: isIOS ? 2 : theme.dialogTheme.elevation,
      ),
      cardTheme: theme.cardTheme.copyWith(
        elevation: 0,
      ),
    );
  }
}
