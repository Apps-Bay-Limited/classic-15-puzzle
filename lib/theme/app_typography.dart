import 'package:flutter/material.dart';

/// Typography helpers built on ManRope via [ThemeData.textTheme].
///
/// Numeric telemetry styles always enable [FontFeature.tabularFigures] so live
/// timers and move counters never jitter horizontally while updating.
abstract final class AppTypography {
  static const String fontFamily = 'ManRope';

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  /// Uppercase stat / section labels (MOVES, TIME, RECENT LOG).
  static TextStyle statLabel(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Theme.of(context).textTheme.labelSmall!.copyWith(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
          color: colorScheme.onSurfaceVariant,
        );
  }

  /// Compact uppercase labels inside accent cards.
  static TextStyle accentLabel(BuildContext context, Color color) {
    return statLabel(context).copyWith(fontSize: 9.5, color: color);
  }

  /// Primary stat values on cards and dialogs (tabular numerals).
  static TextStyle statValue(BuildContext context) {
    return Theme.of(context).textTheme.titleLarge!.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          fontFeatures: tabular,
          color: Theme.of(context).colorScheme.onSurface,
        );
  }

  /// Large stat values (victory dialog).
  static TextStyle statValueLarge(BuildContext context) {
    return statValue(context).copyWith(fontSize: 22);
  }

  /// Section headers inside scrollable content.
  static TextStyle sectionHeader(BuildContext context) {
    return Theme.of(context).textTheme.labelSmall!.copyWith(
          fontSize: 11,
          letterSpacing: 1.4,
          fontWeight: FontWeight.w800,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        );
  }

  /// App bar title.
  static TextStyle appBarTitle(BuildContext context) {
    return Theme.of(context).textTheme.titleLarge!.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        );
  }

  /// Dialog titles.
  static TextStyle dialogTitle(BuildContext context) {
    return Theme.of(context).textTheme.titleLarge!.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        );
  }
}
