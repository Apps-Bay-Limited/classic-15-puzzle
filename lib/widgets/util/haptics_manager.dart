import 'package:classic_15_puzzle/config/ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Centralized haptic feedback helper that respects the user's Haptic Feedback
/// preference in [ConfigUiContainer].
abstract final class HapticsManager {
  static bool _isEnabled(BuildContext? context) {
    if (context == null) return true;
    return ConfigUiContainer.of(context)?.isHapticsEnabled ?? true;
  }

  static void selection([BuildContext? context]) {
    if (_isEnabled(context)) HapticFeedback.selectionClick();
  }

  static void light([BuildContext? context]) {
    if (_isEnabled(context)) HapticFeedback.lightImpact();
  }

  static void medium([BuildContext? context]) {
    if (_isEnabled(context)) HapticFeedback.mediumImpact();
  }

  static void heavy([BuildContext? context]) {
    if (_isEnabled(context)) HapticFeedback.heavyImpact();
  }

  static void victory([BuildContext? context]) {
    if (_isEnabled(context)) HapticFeedback.vibrate();
  }
}
