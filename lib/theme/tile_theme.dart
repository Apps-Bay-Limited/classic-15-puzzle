import 'package:classic_15_puzzle/theme/app_colors.dart';
import 'package:flutter/material.dart';

enum TileThemeId { classic, midnight, sunset, mint }

/// A sellable tactile material palette for the puzzle board and tiles.
///
/// [TileThemeId.classic] is always free; the rest unlock via the rewarded-ad
/// Theme Unlock flow. Display names are localized separately (see
/// `themeDisplayName` in sheets.dart) since this model has no [BuildContext].
class TileTheme {
  final TileThemeId id;

  /// Primary solid color for matched (in-place) tiles and swatches.
  final Color color;

  /// Lighter upper gradient stop for matched tiles.
  final Color matchedTop;

  /// Deeper lower gradient stop for matched tiles.
  final Color matchedBottom;

  /// 3D bottom lip color for matched tiles.
  final Color matchedLip;

  /// Light-mode ceramic surface colors for unmatched tiles.
  final Color unmatchedTopLight;
  final Color unmatchedBottomLight;
  final Color unmatchedLipLight;
  final Color unmatchedTextLight;

  /// Dark-mode anodized surface colors for unmatched tiles.
  final Color unmatchedTopDark;
  final Color unmatchedBottomDark;
  final Color unmatchedLipDark;
  final Color unmatchedTextDark;

  /// Recessed board tray frame & inner slot well colors.
  final Color trayLight;
  final Color trayRimLight;
  final Color traySlotLight;
  final Color trayDark;
  final Color trayRimDark;
  final Color traySlotDark;

  /// Luminous spark & glint tint used for tile lock-in and row celebrations.
  final Color sparkColor;

  const TileTheme({
    required this.id,
    required this.color,
    required this.matchedTop,
    required this.matchedBottom,
    required this.matchedLip,
    required this.unmatchedTopLight,
    required this.unmatchedBottomLight,
    required this.unmatchedLipLight,
    required this.unmatchedTextLight,
    required this.unmatchedTopDark,
    required this.unmatchedBottomDark,
    required this.unmatchedLipDark,
    required this.unmatchedTextDark,
    required this.trayLight,
    required this.trayRimLight,
    required this.traySlotLight,
    required this.trayDark,
    required this.trayRimDark,
    required this.traySlotDark,
    required this.sparkColor,
  });

  static const classic = TileTheme(
    id: TileThemeId.classic,
    color: AppColors.tileFill,
    matchedTop: Color(0xFFDF853B),
    matchedBottom: Color(0xFFB35718),
    matchedLip: Color(0xFF7D3A0D),
    unmatchedTopLight: Color(0xFFFCF8F2),
    unmatchedBottomLight: Color(0xFFEFE6DA),
    unmatchedLipLight: Color(0xFFD2C4B2),
    unmatchedTextLight: Color(0xFF392B22),
    unmatchedTopDark: Color(0xFF38302B),
    unmatchedBottomDark: Color(0xFF2B2420),
    unmatchedLipDark: Color(0xFF1A1512),
    unmatchedTextDark: Color(0xFFF3EBE2),
    trayLight: Color(0xFF3A2E26),
    trayRimLight: Color(0xFF4D3E34),
    traySlotLight: Color(0xFF281F19),
    trayDark: Color(0xFF1E1814),
    trayRimDark: Color(0xFF332A24),
    traySlotDark: Color(0xFF120E0C),
    sparkColor: Color(0xFFFFC15E),
  );

  static const midnight = TileTheme(
    id: TileThemeId.midnight,
    color: Color(0xFF38578E),
    matchedTop: Color(0xFF4D72B2),
    matchedBottom: Color(0xFF2B4678),
    matchedLip: Color(0xFF1B2F54),
    unmatchedTopLight: Color(0xFFF5F8FD),
    unmatchedBottomLight: Color(0xFFE3EAF5),
    unmatchedLipLight: Color(0xFFC1CEE2),
    unmatchedTextLight: Color(0xFF1E2C44),
    unmatchedTopDark: Color(0xFF283142),
    unmatchedBottomDark: Color(0xFF1E2534),
    unmatchedLipDark: Color(0xFF111621),
    unmatchedTextDark: Color(0xFFE9EFFA),
    trayLight: Color(0xFF212B3F),
    trayRimLight: Color(0xFF32405C),
    traySlotLight: Color(0xFF151C2B),
    trayDark: Color(0xFF121722),
    trayRimDark: Color(0xFF252E42),
    traySlotDark: Color(0xFF0A0E16),
    sparkColor: Color(0xFF84B4FF),
  );

  static const sunset = TileTheme(
    id: TileThemeId.sunset,
    color: Color(0xFFDD5B3E),
    matchedTop: Color(0xFFF17557),
    matchedBottom: Color(0xFFC24328),
    matchedLip: Color(0xFF8C2B17),
    unmatchedTopLight: Color(0xFFFDF6F2),
    unmatchedBottomLight: Color(0xFFF3E4DB),
    unmatchedLipLight: Color(0xFFDBC2B3),
    unmatchedTextLight: Color(0xFF44251D),
    unmatchedTopDark: Color(0xFF382723),
    unmatchedBottomDark: Color(0xFF2B1D1A),
    unmatchedLipDark: Color(0xFF1A100E),
    unmatchedTextDark: Color(0xFFFBECE6),
    trayLight: Color(0xFF452B25),
    trayRimLight: Color(0xFF5C3A32),
    traySlotLight: Color(0xFF2F1C18),
    trayDark: Color(0xFF221512),
    trayRimDark: Color(0xFF3A2520),
    traySlotDark: Color(0xFF140C0A),
    sparkColor: Color(0xFFFFA585),
  );

  static const mint = TileTheme(
    id: TileThemeId.mint,
    color: Color(0xFF2E8560),
    matchedTop: Color(0xFF40A278),
    matchedBottom: Color(0xFF216D4D),
    matchedLip: Color(0xFF144A33),
    unmatchedTopLight: Color(0xFFF3FAF7),
    unmatchedBottomLight: Color(0xFFE0EFE8),
    unmatchedLipLight: Color(0xFFBDD8CB),
    unmatchedTextLight: Color(0xFF19382C),
    unmatchedTopDark: Color(0xFF23342D),
    unmatchedBottomDark: Color(0xFF1A2822),
    unmatchedLipDark: Color(0xFF0E1713),
    unmatchedTextDark: Color(0xFFE5F5ED),
    trayLight: Color(0xFF20362D),
    trayRimLight: Color(0xFF2E4D40),
    traySlotLight: Color(0xFF14241E),
    trayDark: Color(0xFF121F1A),
    trayRimDark: Color(0xFF22382F),
    traySlotDark: Color(0xFF0B1310),
    sparkColor: Color(0xFF72E8B4),
  );

  static const List<TileTheme> all = [classic, midnight, sunset, mint];

  static TileTheme byId(TileThemeId id) =>
      all.firstWhere((theme) => theme.id == id, orElse: () => classic);

  /// Light wash used for compact previews or legacy consumers.
  Color get unmatchedBackground => color.withValues(alpha: 0.16);

  Color unmatchedTop(bool isDark) =>
      isDark ? unmatchedTopDark : unmatchedTopLight;

  Color unmatchedBottom(bool isDark) =>
      isDark ? unmatchedBottomDark : unmatchedBottomLight;

  Color unmatchedLip(bool isDark) =>
      isDark ? unmatchedLipDark : unmatchedLipLight;

  Color unmatchedText(bool isDark) =>
      isDark ? unmatchedTextDark : unmatchedTextLight;

  Color trayColor(bool isDark) => isDark ? trayDark : trayLight;

  Color trayRimColor(bool isDark) => isDark ? trayRimDark : trayRimLight;

  Color traySlotColor(bool isDark) => isDark ? traySlotDark : traySlotLight;
}
