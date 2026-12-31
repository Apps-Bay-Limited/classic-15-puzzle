import 'package:classic_15_puzzle/theme/app_motion.dart';
import 'package:classic_15_puzzle/theme/app_radii.dart';
import 'package:classic_15_puzzle/theme/app_spacing.dart';
import 'package:flutter/material.dart';

/// Tactile action dock button with spring press compression, optional short
/// label underneath, and corner resource badge (e.g. hints remaining).
class GameActionButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final String? label;
  final bool isLoading;
  final bool isActive;
  final Color? activeColor;

  /// Small count shown in the corner, e.g. hints remaining. Hidden while
  /// [isLoading].
  final String? badge;

  /// Draws [badge] in the error color instead of the primary one, to mark an
  /// exhausted resource.
  final bool isBadgeDepleted;

  /// Optional hold gesture callbacks (used by Photo Mode's Hold-to-Peek).
  final VoidCallback? onPressDown;
  final VoidCallback? onPressUp;

  const GameActionButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.label,
    this.isLoading = false,
    this.isActive = false,
    this.activeColor,
    this.badge,
    this.isBadgeDepleted = false,
    this.onPressDown,
    this.onPressUp,
  });

  @override
  State<GameActionButton> createState() => _GameActionButtonState();
}

class _GameActionButtonState extends State<GameActionButton> {
  bool _isPressed = false;

  bool get _isInteractive =>
      widget.isLoading ||
      widget.onPressed != null ||
      widget.onPressDown != null;

  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = _isInteractive;
    final activeAccent = widget.activeColor ?? colorScheme.primary;

    final Color bgColor;
    final Color fgColor;
    final Color borderColor;

    if (!enabled) {
      bgColor = colorScheme.surfaceContainerLow;
      fgColor = colorScheme.onSurface.withValues(alpha: 0.28);
      borderColor = colorScheme.outlineVariant.withValues(alpha: 0.45);
    } else if (widget.isActive) {
      bgColor = activeAccent.withValues(alpha: isDark ? 0.22 : 0.14);
      fgColor = activeAccent;
      borderColor = activeAccent.withValues(alpha: 0.45);
    } else {
      bgColor = colorScheme.surfaceContainer;
      fgColor = colorScheme.onSurface;
      borderColor = colorScheme.outlineVariant.withValues(
        alpha: isDark ? 0.85 : 0.95,
      );
    }

    Widget buttonBody = AnimatedScale(
      scale: _isPressed && !AppMotion.disableAnimations(context) ? 0.92 : 1.0,
      duration: AppMotion.duration(context, 90),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: AppMotion.duration(context, 150),
        curve: Curves.easeOutCubic,
        width: 56,
        height: 50,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          border: Border.all(color: borderColor),
          boxShadow: enabled && !isDark && !_isPressed
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.045),
                    blurRadius: 8,
                    offset: const Offset(0, 2.5),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: widget.isLoading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  valueColor: AlwaysStoppedAnimation<Color>(activeAccent),
                ),
              )
            : Icon(widget.icon, size: 23, color: fgColor),
      ),
    );

    final badge = widget.badge;
    if (badge != null && !widget.isLoading) {
      final badgeBg =
          widget.isBadgeDepleted ? colorScheme.error : activeAccent;
      final badgeFg = widget.isBadgeDepleted
          ? colorScheme.onError
          : (ThemeData.estimateBrightnessForColor(badgeBg) == Brightness.light
              ? const Color(0xFF1C140F)
              : Colors.white);
      buttonBody = Stack(
        clipBehavior: Clip.none,
        children: [
          buttonBody,
          Positioned(
            top: -5,
            right: -5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1),
              constraints: const BoxConstraints(minWidth: 19),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: colorScheme.surface,
                  width: 1.8,
                ),
              ),
              child: Text(
                badge,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: badgeFg,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: widget.tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled
              ? (_) {
                  _setPressed(true);
                  widget.onPressDown?.call();
                }
              : null,
          onTapUp: enabled
              ? (_) {
                  _setPressed(false);
                  widget.onPressUp?.call();
                }
              : null,
          onTapCancel: enabled
              ? () {
                  _setPressed(false);
                  widget.onPressUp?.call();
                }
              : null,
          onTap: widget.isLoading ? null : widget.onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSpacing.minTouchTarget,
              minHeight: AppSpacing.minTouchTarget,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                buttonBody,
                if (widget.label != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    widget.label!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: enabled
                              ? (widget.isActive
                                  ? activeAccent
                                  : colorScheme.onSurfaceVariant)
                              : colorScheme.onSurface.withValues(alpha: 0.3),
                        ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
