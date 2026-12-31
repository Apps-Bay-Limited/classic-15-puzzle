import 'dart:math';
import 'dart:ui' as ui;

import 'package:classic_15_puzzle/l10n/generated/app_localizations.dart';
import 'package:classic_15_puzzle/theme/app_motion.dart';
import 'package:classic_15_puzzle/theme/app_typography.dart';
import 'package:flutter/material.dart' hide Chip;

/// Tactile, sculpted 3D puzzle tile matching the walnut/ivory/amber craft of
/// the app icon.
///
/// Features physical press-down depth compression, overhead studio gradient,
/// crisp top specular bevel, colorblind-safe lock-in indicator, diagonal lock
/// glint sweep, and pulsing hint spotlight.
class ChipWidget extends StatefulWidget {
  final String? text;
  final VoidCallback? onPressed;
  final Color topColor;
  final Color bottomColor;
  final Color lipColor;
  final Color fontColor;
  final Color sparkColor;
  final double fontSize;
  final double size;
  final double tileSize;
  final bool isMatched;
  final bool isHinted;
  final bool isGuidedNeighbor;
  final Point<int>? hintDirection;
  final bool isDragging;

  /// When true (Memory Mode), smoothly conceals the numeral on unmatched tiles.
  final bool hideNumber;

  /// `0.0` at rest; animates `0.0 -> 1.0` to sweep a diagonal specular sheen
  /// across the tile face when it locks into place or during celebrations.
  final double glintProgress;

  /// When both this and [photoSrcRect] are set (photo puzzle mode), the
  /// corresponding slice of [photoImage] is painted instead of [text].
  final ui.Image? photoImage;
  final Rect? photoSrcRect;

  /// Optional compact corner number overlay shown during photo mode when
  /// enabled by the player.
  final String? photoOverlayNumber;

  const ChipWidget({
    super.key,
    required this.text,
    required this.topColor,
    required this.bottomColor,
    required this.lipColor,
    required this.fontColor,
    required this.sparkColor,
    required this.fontSize,
    required this.size,
    this.tileSize = 64.0,
    this.isMatched = false,
    this.isHinted = false,
    this.isGuidedNeighbor = false,
    this.hintDirection,
    this.isDragging = false,
    this.hideNumber = false,
    this.glintProgress = 0.0,
    this.onPressed,
    this.photoImage,
    this.photoSrcRect,
    this.photoOverlayNumber,
  });

  @override
  State<ChipWidget> createState() => _ChipWidgetState();
}

class _ChipWidgetState extends State<ChipWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;
  late final Animation<double> _pressAnim;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 85),
    );
    _pressAnim = CurvedAnimation(
      parent: _pressController,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  void _onTapDown() {
    if (!AppMotion.disableAnimations(context)) {
      _pressController.forward();
    }
  }

  void _onTapEnd() {
    if (!AppMotion.disableAnimations(context)) {
      _pressController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = widget.size < 150;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tilePadding = isCompact ? (widget.tileSize < 18 ? 1.2 : 1.8) : 4.0;
    final radius = isCompact
        ? (widget.tileSize * 0.20).clamp(2.2, 4.5)
        : (widget.fontSize * 0.48).clamp(10.0, 17.0);
    final baseLip = isCompact ? (widget.tileSize < 18 ? 1.0 : 1.4) : 3.5;

    final photoImage = widget.photoImage;
    final photoSrcRect = widget.photoSrcRect;
    final isPhoto = photoImage != null && photoSrcRect != null;

    final tileFaceContent = AnimatedSwitcher(
      duration: AppMotion.duration(context, 220),
      child: isPhoto
          ? Stack(
              key: const ValueKey('photo'),
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _PhotoTilePainter(
                    image: photoImage,
                    srcRect: photoSrcRect,
                  ),
                ),
                // Subtle top specular inner rim so photo tiles still read as
                // crafted physical blocks.
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius - 1),
                    border: Border.all(
                      color: widget.isMatched
                          ? widget.sparkColor.withValues(alpha: 0.75)
                          : Colors.white.withValues(alpha: 0.22),
                      width: widget.isMatched ? 1.5 : 0.8,
                    ),
                  ),
                ),
                if (widget.photoOverlayNumber != null && !isCompact)
                  Positioned(
                    top: 5,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.52),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        widget.photoOverlayNumber!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTypography.tabular,
                        ),
                      ),
                    ),
                  ),
                if (widget.isMatched && !isCompact)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: widget.sparkColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.45),
                            blurRadius: 3,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            )
          : Stack(
              key: const ValueKey('text'),
              fit: StackFit.expand,
              children: [
                // Subtle top bevel gleam
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: isCompact ? 2 : 5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(radius),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(
                            alpha: widget.isMatched
                                ? 0.34
                                : (isDark ? 0.14 : 0.72),
                          ),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                // Colorblind-safe subtle locked-in marker dot on matched tiles
                if (widget.isMatched && !isCompact)
                  Positioned(
                    top: 7,
                    right: 7,
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.58),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                // Numeral (animated in sync with the tile face gradient so
                // matched <-> unmatched transitions never desync text color;
                // smoothly fades into minimal ceramic in Memory mode).
                Center(
                  child: AnimatedOpacity(
                    opacity: widget.hideNumber ? 0.0 : 1.0,
                    duration: AppMotion.duration(context, 280),
                    curve: Curves.easeInOutCubic,
                    child: AnimatedDefaultTextStyle(
                      duration: AppMotion.duration(context, 170),
                      curve: Curves.easeOutCubic,
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontWeight: FontWeight.w800,
                        fontSize: widget.fontSize,
                        color: widget.fontColor,
                        letterSpacing: -0.8,
                        height: 1.0,
                        fontFeatures: AppTypography.tabular,
                        shadows: widget.isMatched
                            ? [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.24),
                                  offset: const Offset(0, 1.2),
                                  blurRadius: 2.0,
                                ),
                              ]
                            : null,
                      ),
                      child: Text(widget.text ?? ''),
                    ),
                  ),
                ),
                // Subtle center engraved dot on hidden Memory tiles so they
                // feel intentionally crafted rather than broken/empty.
                if (widget.hideNumber && !isCompact)
                  Center(
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: widget.fontColor.withValues(alpha: 0.22),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
    );

    Widget buildSculptedTile(double pressValue) {
      final currentLip = baseLip * (1.0 - pressValue * 0.55);
      final pressOffsetY = (baseLip - currentLip);
      final pressScale = 1.0 - pressValue * 0.035;
      final dragScale = widget.isDragging ? 1.03 : 1.0;

      return Transform.scale(
        scale: pressScale * dragScale,
        child: Transform.translate(
          offset: Offset(0, pressOffsetY),
          child: AnimatedContainer(
            duration: AppMotion.duration(context, 170),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: widget.lipColor,
              borderRadius: BorderRadius.circular(radius),
              boxShadow: isCompact
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: widget.isDragging ? 0.42 : 0.28,
                        ),
                        blurRadius: widget.isDragging ? 12 : 4.5,
                        offset: Offset(0, widget.isDragging ? 6 : 2.5),
                      ),
                      if (widget.isHinted)
                        BoxShadow(
                          color: widget.sparkColor.withValues(alpha: 0.65),
                          blurRadius: 14,
                          spreadRadius: 1.5,
                        ),
                    ],
            ),
            child: Padding(
              padding: EdgeInsets.only(bottom: currentLip),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius - 0.5),
                child: AnimatedContainer(
                  duration: AppMotion.duration(context, 170),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    gradient: isPhoto
                        ? null
                        : LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [widget.topColor, widget.bottomColor],
                          ),
                    color: isPhoto ? widget.bottomColor : null,
                    borderRadius: BorderRadius.circular(radius - 0.5),
                    border: Border.all(
                      color: widget.isHinted
                          ? widget.sparkColor
                          : (widget.isGuidedNeighbor
                              ? widget.sparkColor.withValues(alpha: 0.78)
                              : (widget.isMatched
                                  ? Colors.white.withValues(alpha: 0.28)
                                  : (isDark
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : Colors.white.withValues(alpha: 0.80)))),
                      width: widget.isHinted
                          ? 2.4
                          : (widget.isGuidedNeighbor
                              ? 1.8
                              : (isCompact ? 0.5 : 1.0)),
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Material(
                        type: MaterialType.transparency,
                        child: IgnorePointer(
                          ignoring: widget.onPressed == null,
                          child: InkWell(
                            onTap: widget.onPressed,
                            onTapDown: (_) => _onTapDown(),
                            onTapUp: (_) => _onTapEnd(),
                            onTapCancel: _onTapEnd,
                            splashColor:
                                widget.sparkColor.withValues(alpha: 0.22),
                            highlightColor: Colors.transparent,
                            borderRadius: BorderRadius.circular(radius - 0.5),
                            child: tileFaceContent,
                          ),
                        ),
                      ),
                      // Diagonal specular sheen glint on lock-in / victory wave
                      if (widget.glintProgress > 0.0 &&
                          widget.glintProgress < 1.0 &&
                          !isCompact)
                        IgnorePointer(
                          child: CustomPaint(
                            painter: _GlintPainter(
                              progress: widget.glintProgress,
                              color: widget.sparkColor,
                            ),
                          ),
                        ),
                      // Hint directional badge
                      if (widget.isHinted && !isCompact)
                        IgnorePointer(
                          child: _HintOverlayBadge(
                            direction: widget.hintDirection,
                            accentColor: widget.sparkColor,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final tileWidget = AppMotion.disableAnimations(context)
        ? buildSculptedTile(0.0)
        : AnimatedBuilder(
            animation: _pressAnim,
            builder: (context, _) => buildSculptedTile(_pressAnim.value),
          );

    final l10n = AppLocalizations.of(context)!;
    return Semantics(
      label: widget.text != null
          ? l10n.tileLabel(widget.text!)
          : (widget.photoOverlayNumber != null
              ? l10n.tileLabel(widget.photoOverlayNumber!)
              : l10n.emptyTileLabel),
      button: widget.onPressed != null,
      child: Padding(
        padding: EdgeInsets.all(tilePadding),
        child: tileWidget,
      ),
    );
  }
}

class _HintOverlayBadge extends StatelessWidget {
  final Point<int>? direction;
  final Color accentColor;

  const _HintOverlayBadge({
    required this.direction,
    required this.accentColor,
  });

  IconData _arrowIcon() {
    final d = direction;
    if (d == null) return Icons.lightbulb_rounded;
    if (d.x > 0) return Icons.arrow_forward_rounded;
    if (d.x < 0) return Icons.arrow_back_rounded;
    if (d.y > 0) return Icons.arrow_downward_rounded;
    if (d.y < 0) return Icons.arrow_upward_rounded;
    return Icons.lightbulb_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.22),
      ),
      alignment: Alignment.bottomRight,
      padding: const EdgeInsets.all(5),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: accentColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 4,
            ),
          ],
        ),
        child: Icon(
          _arrowIcon(),
          size: 13,
          color: const Color(0xFF231810),
        ),
      ),
    );
  }
}

/// Paints a soft angled specular light band sweeping across a tile face.
class _GlintPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _GlintPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final diag = size.width + size.height;
    final bandWidth = size.width * 0.45;
    final centerPos = -bandWidth + (diag + bandWidth * 2) * progress;

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.0),
          Color.lerp(Colors.white, color, 0.35)!.withValues(alpha: 0.55),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(
        Rect.fromLTWH(
          centerPos - bandWidth,
          0,
          bandWidth * 2,
          size.height,
        ),
      );

    canvas.translate(centerPos, size.height * 0.5);
    canvas.rotate(-pi / 5);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset.zero,
        width: bandWidth,
        height: diag * 1.4,
      ),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GlintPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Paints one fixed slice of a shared photo-mode image into a tile.
class _PhotoTilePainter extends CustomPainter {
  final ui.Image image;
  final Rect srcRect;

  const _PhotoTilePainter({required this.image, required this.srcRect});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawImageRect(
      image,
      srcRect,
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant _PhotoTilePainter oldDelegate) =>
      oldDelegate.image != image || oldDelegate.srcRect != srcRect;
}
