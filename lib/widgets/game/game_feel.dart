import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Squirrel-Eiserloh trauma-based board shake model.
///
/// Events add trauma in `[0, 1]`; trauma decays linearly over real time while
/// actual displacement scales quadratically (`trauma^2 * strength`) using
/// layered incommensurate sine waves (smooth, never per-frame random static).
/// Strictly snaps back to [Offset.zero] and `0.0` rotation when trauma reaches
/// zero.
class TraumaShakeController extends ChangeNotifier {
  final double decayRate;
  final Offset maxOffset;
  final double maxRollRadians;

  double _trauma = 0.0;
  double _time = 0.0;
  double _strength = 1.0;

  Offset _offset = Offset.zero;
  double _rotation = 0.0;

  TraumaShakeController({
    this.decayRate = 2.6,
    this.maxOffset = const Offset(7.0, 5.5),
    this.maxRollRadians = 0.012,
  });

  double get trauma => _trauma;
  Offset get offset => _offset;
  double get rotation => _rotation;
  bool get isActive => _trauma > 0.0;

  double get strength => _strength;
  set strength(double value) {
    _strength = value.clamp(0.0, 1.0);
    if (_strength == 0.0) {
      reset();
    }
  }

  void addTrauma(double amount) {
    if (_strength <= 0.0 || amount <= 0.0) return;
    _trauma = (_trauma + amount).clamp(0.0, 1.0);
    _recomputeTransform();
    notifyListeners();
  }

  /// Advances trauma decay by [dtSeconds] real-time seconds.
  void step(double dtSeconds) {
    if (_trauma <= 0.0) return;
    final clampedDt = dtSeconds.clamp(0.0, 0.05);
    _trauma = max(0.0, _trauma - decayRate * clampedDt);
    _time += clampedDt * 34.0;
    _recomputeTransform();
    notifyListeners();
  }

  void _recomputeTransform() {
    if (_trauma <= 0.0 || _strength <= 0.0) {
      _trauma = 0.0;
      _offset = Offset.zero;
      _rotation = 0.0;
      return;
    }
    final shake = _trauma * _trauma * _strength;
    final nx = 0.65 * sin(_time * 1.7 + 0.4) + 0.35 * sin(_time * 3.1 + 1.2);
    final ny = 0.65 * sin(_time * 2.3 + 2.1) + 0.35 * sin(_time * 3.7 + 0.3);
    final nr = 0.70 * sin(_time * 1.3 + 0.9) + 0.30 * sin(_time * 2.9 + 2.6);
    _offset = Offset(maxOffset.dx * shake * nx, maxOffset.dy * shake * ny);
    _rotation = maxRollRadians * shake * nr;
  }

  void reset() {
    if (_trauma == 0.0 && _offset == Offset.zero && _rotation == 0.0) return;
    _trauma = 0.0;
    _offset = Offset.zero;
    _rotation = 0.0;
    notifyListeners();
  }
}

enum _ParticleShape { diamond, circle, ribbon }

class _Particle {
  double x = 0;
  double y = 0;
  double vx = 0;
  double vy = 0;
  double gravity = 0;
  double drag = 0.96;
  double size = 4;
  double aspect = 1.0;
  double rotation = 0;
  double vRotation = 0;
  double age = 0;
  double life = 0.5;
  Color color = Colors.amber;
  _ParticleShape shape = _ParticleShape.diamond;
  bool alive = false;
}

class _PulseRing {
  double x = 0;
  double y = 0;
  double startRadius = 10;
  double endRadius = 50;
  double age = 0;
  double life = 0.35;
  Color color = Colors.amber;
  bool alive = false;
}

/// Lightweight pooled particle + pulse-ring + confetti canvas engine.
///
/// Runs a [Ticker] only while at least one particle or ring is alive, so it
/// consumes zero frames when the board is resting.
class BoardEffectsController extends ChangeNotifier {
  static const int _maxParticles = 96;
  static const int _maxRings = 10;

  final List<_Particle> _particles =
      List.generate(_maxParticles, (_) => _Particle());
  final List<_PulseRing> _rings = List.generate(_maxRings, (_) => _PulseRing());
  final Random _rng = Random();

  bool _hasActive = false;
  bool get hasActive => _hasActive;

  void clear() {
    for (final p in _particles) {
      p.alive = false;
    }
    for (final r in _rings) {
      r.alive = false;
    }
    if (_hasActive) {
      _hasActive = false;
      notifyListeners();
    }
  }

  _Particle? _allocParticle() {
    for (final p in _particles) {
      if (!p.alive) return p;
    }
    return null;
  }

  _PulseRing? _allocRing() {
    for (final r in _rings) {
      if (!r.alive) return r;
    }
    return null;
  }

  /// Gentle warm spark burst + expanding soft halo when a tile locks into its
  /// solved home square.
  void emitTileLock({
    required Offset center,
    required double tileSize,
    required Color accentColor,
  }) {
    final ring = _allocRing();
    if (ring != null) {
      ring
        ..x = center.dx
        ..y = center.dy
        ..startRadius = tileSize * 0.28
        ..endRadius = tileSize * 0.68
        ..age = 0
        ..life = 0.36
        ..color = accentColor
        ..alive = true;
    }

    const count = 8;
    for (var i = 0; i < count; i++) {
      final p = _allocParticle();
      if (p == null) break;
      final angle = (i / count) * 2 * pi + (_rng.nextDouble() - 0.5) * 0.45;
      final speed = tileSize * (0.95 + _rng.nextDouble() * 0.85);
      p
        ..x = center.dx + cos(angle) * tileSize * 0.22
        ..y = center.dy + sin(angle) * tileSize * 0.22
        ..vx = cos(angle) * speed
        ..vy = sin(angle) * speed
        ..gravity = 40
        ..drag = 0.90
        ..size = 3.2 + _rng.nextDouble() * 2.8
        ..aspect = 1.0
        ..rotation = _rng.nextDouble() * pi
        ..vRotation = (_rng.nextDouble() - 0.5) * 8.0
        ..age = 0
        ..life = 0.34 + _rng.nextDouble() * 0.16
        ..color = i.isEven ? accentColor : Colors.white
        ..shape = i % 3 == 0 ? _ParticleShape.circle : _ParticleShape.diamond
        ..alive = true;
    }

    _hasActive = true;
    notifyListeners();
  }

  /// Celebratory sweep of golden sparks along a freshly solved row or column.
  void emitLineComplete({
    required List<Offset> tileCenters,
    required double tileSize,
    required Color accentColor,
  }) {
    for (final center in tileCenters) {
      final ring = _allocRing();
      if (ring != null) {
        ring
          ..x = center.dx
          ..y = center.dy
          ..startRadius = tileSize * 0.24
          ..endRadius = tileSize * 0.78
          ..age = 0
          ..life = 0.42
          ..color = accentColor
          ..alive = true;
      }

      for (var i = 0; i < 5; i++) {
        final p = _allocParticle();
        if (p == null) break;
        final angle = _rng.nextDouble() * 2 * pi;
        final speed = tileSize * (1.1 + _rng.nextDouble() * 1.1);
        p
          ..x = center.dx
          ..y = center.dy
          ..vx = cos(angle) * speed
          ..vy = sin(angle) * speed - tileSize * 0.35
          ..gravity = 160
          ..drag = 0.93
          ..size = 3.5 + _rng.nextDouble() * 3.0
          ..aspect = 1.0
          ..rotation = _rng.nextDouble() * pi
          ..vRotation = (_rng.nextDouble() - 0.5) * 10.0
          ..age = 0
          ..life = 0.45 + _rng.nextDouble() * 0.22
          ..color = i.isEven ? accentColor : const Color(0xFFFFE29A)
          ..shape = _ParticleShape.diamond
          ..alive = true;
      }
    }

    _hasActive = true;
    notifyListeners();
  }

  /// Full-board victory confetti fountain.
  void emitVictoryBurst({
    required Size areaSize,
    required Color primaryAccent,
  }) {
    final palette = [
      primaryAccent,
      const Color(0xFFFFC145),
      const Color(0xFFE8664A),
      const Color(0xFF3F9E74),
      const Color(0xFF5D8CE0),
      const Color(0xFFFFF4DE),
    ];
    final origin = Offset(areaSize.width * 0.5, areaSize.height * 0.42);

    for (var i = 0; i < 52; i++) {
      final p = _allocParticle();
      if (p == null) break;
      final angle = -pi * 0.5 + (_rng.nextDouble() - 0.5) * pi * 1.35;
      final speed = 150 + _rng.nextDouble() * 320;
      final isRibbon = i % 3 != 0;
      p
        ..x = origin.dx + (_rng.nextDouble() - 0.5) * areaSize.width * 0.45
        ..y = origin.dy + (_rng.nextDouble() - 0.5) * areaSize.height * 0.25
        ..vx = cos(angle) * speed
        ..vy = sin(angle) * speed - 75
        ..gravity = 420
        ..drag = 0.975
        ..size = isRibbon
            ? (5.5 + _rng.nextDouble() * 4.5)
            : (4.0 + _rng.nextDouble() * 3.0)
        ..aspect = isRibbon ? (0.42 + _rng.nextDouble() * 0.25) : 1.0
        ..rotation = _rng.nextDouble() * 2 * pi
        ..vRotation = (_rng.nextDouble() - 0.5) * 11.0
        ..age = 0
        ..life = 0.85 + _rng.nextDouble() * 0.55
        ..color = palette[i % palette.length]
        ..shape = isRibbon ? _ParticleShape.ribbon : _ParticleShape.diamond
        ..alive = true;
    }

    _hasActive = true;
    notifyListeners();
  }

  void step(double dtSeconds) {
    if (!_hasActive) return;
    final dt = dtSeconds.clamp(0.0, 0.05);
    var anyAlive = false;

    for (final p in _particles) {
      if (!p.alive) continue;
      p.age += dt;
      if (p.age >= p.life) {
        p.alive = false;
        continue;
      }
      final damp = pow(p.drag, dt * 60.0).toDouble();
      p.vx *= damp;
      p.vy = p.vy * damp + p.gravity * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.rotation += p.vRotation * dt;
      anyAlive = true;
    }

    for (final r in _rings) {
      if (!r.alive) continue;
      r.age += dt;
      if (r.age >= r.life) {
        r.alive = false;
        continue;
      }
      anyAlive = true;
    }

    _hasActive = anyAlive;
    notifyListeners();
  }
}

/// Renders pooled particles and pulse rings smoothly with an on-demand Ticker.
class BoardEffectsOverlay extends StatefulWidget {
  final BoardEffectsController controller;

  const BoardEffectsOverlay({super.key, required this.controller});

  @override
  State<BoardEffectsOverlay> createState() => _BoardEffectsOverlayState();
}

class _BoardEffectsOverlayState extends State<BoardEffectsOverlay>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    widget.controller.addListener(_syncTicker);
    _syncTicker();
  }

  @override
  void didUpdateWidget(BoardEffectsOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncTicker);
      widget.controller.addListener(_syncTicker);
      _syncTicker();
    }
  }

  void _syncTicker() {
    if (widget.controller.hasActive && !_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    } else if (!widget.controller.hasActive && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 0.016
        : (elapsed - _lastTick).inMicroseconds / 1000000.0;
    _lastTick = elapsed;
    widget.controller.step(dt);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncTicker);
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _BoardEffectsPainter(widget.controller),
        size: Size.infinite,
      ),
    );
  }
}

class _BoardEffectsPainter extends CustomPainter {
  final BoardEffectsController controller;

  _BoardEffectsPainter(this.controller) : super(repaint: controller);

  @override
  void paint(Canvas canvas, Size size) {
    if (!controller.hasActive) return;

    final ringPaint = Paint()..style = PaintingStyle.stroke;
    for (final r in controller._rings) {
      if (!r.alive) continue;
      final t = (r.age / r.life).clamp(0.0, 1.0);
      final eased = Curves.easeOutCubic.transform(t);
      final radius = r.startRadius + (r.endRadius - r.startRadius) * eased;
      final alpha = (1.0 - eased) * 0.65;
      ringPaint
        ..color = r.color.withValues(alpha: alpha)
        ..strokeWidth = 2.6 * (1.0 - eased * 0.6);
      canvas.drawCircle(Offset(r.x, r.y), radius, ringPaint);
    }

    final particlePaint = Paint()..style = PaintingStyle.fill;
    for (final p in controller._particles) {
      if (!p.alive) continue;
      final t = (p.age / p.life).clamp(0.0, 1.0);
      // Smooth fade-out on the back half so particles dissolve gracefully.
      final alpha = t < 0.25 ? (t / 0.25) : (1.0 - (t - 0.25) / 0.75);
      final scale = 1.0 - t * 0.35;
      particlePaint.color = p.color.withValues(alpha: alpha.clamp(0.0, 1.0));

      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rotation);

      final s = p.size * scale;
      switch (p.shape) {
        case _ParticleShape.circle:
          canvas.drawCircle(Offset.zero, s * 0.5, particlePaint);
          break;
        case _ParticleShape.diamond:
          final path = Path()
            ..moveTo(0, -s)
            ..lineTo(s * 0.65, 0)
            ..lineTo(0, s)
            ..lineTo(-s * 0.65, 0)
            ..close();
          canvas.drawPath(path, particlePaint);
          break;
        case _ParticleShape.ribbon:
          // Simulate a gentle 3D tumble by oscillating scale along one axis.
          final tumble = (0.35 + 0.65 * cos(p.age * 9.0 + p.rotation).abs());
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset.zero,
                width: s * 1.35,
                height: s * p.aspect * 1.35 * tumble,
              ),
              const Radius.circular(1.5),
            ),
            particlePaint,
          );
          break;
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _BoardEffectsPainter oldDelegate) =>
      oldDelegate.controller != controller;
}

/// Drives a [TraumaShakeController] on demand using a [Ticker], applying the
/// damped translation & micro-rotation solely as a visual transform.
class TraumaShakeHost extends StatefulWidget {
  final TraumaShakeController controller;
  final Widget child;

  const TraumaShakeHost({
    super.key,
    required this.controller,
    required this.child,
  });

  @override
  State<TraumaShakeHost> createState() => _TraumaShakeHostState();
}

class _TraumaShakeHostState extends State<TraumaShakeHost>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    widget.controller.addListener(_syncTicker);
    _syncTicker();
  }

  @override
  void didUpdateWidget(TraumaShakeHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncTicker);
      widget.controller.addListener(_syncTicker);
      _syncTicker();
    }
  }

  void _syncTicker() {
    if (widget.controller.isActive && !_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    } else if (!widget.controller.isActive && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 0.016
        : (elapsed - _lastTick).inMicroseconds / 1000000.0;
    _lastTick = elapsed;
    widget.controller.step(dt);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncTicker);
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, child) {
        final offset = widget.controller.offset;
        final rot = widget.controller.rotation;
        if (offset == Offset.zero && rot == 0.0) {
          return child!;
        }
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..translateByDouble(offset.dx, offset.dy, 0.0, 1.0)
            ..rotateZ(rot),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Crisp floating micro-callout badge (e.g. `ROW 1 LOCKED`, `CHAIN ×3`,
/// `FINAL STRETCH`) that rises gently above the board and fades out cleanly.
class BoardCalloutBanner extends StatefulWidget {
  final int? calloutId;
  final String? text;
  final IconData icon;
  final Color accentColor;
  final bool enabled;

  const BoardCalloutBanner({
    super.key,
    required this.calloutId,
    required this.text,
    required this.icon,
    required this.accentColor,
    this.enabled = true,
  });

  @override
  State<BoardCalloutBanner> createState() => _BoardCalloutBannerState();
}

class _BoardCalloutBannerState extends State<BoardCalloutBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  String? _activeText;
  IconData _activeIcon = Icons.auto_awesome_rounded;
  Color _activeColor = Colors.amber;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
    if (widget.calloutId != null && widget.text != null && widget.enabled) {
      _trigger();
    }
  }

  @override
  void didUpdateWidget(BoardCalloutBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.calloutId != null &&
        widget.calloutId != oldWidget.calloutId &&
        widget.text != null &&
        widget.enabled) {
      _trigger();
    } else if (!widget.enabled && _controller.isAnimating) {
      _controller.stop();
      setState(() => _activeText = null);
    }
  }

  void _trigger() {
    _activeText = widget.text;
    _activeIcon = widget.icon;
    _activeColor = widget.accentColor;
    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_activeText == null || !widget.enabled) {
      return const SizedBox.shrink();
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value;
          if (t == 0.0 || t >= 1.0) return const SizedBox.shrink();

          // Enter 0..0.18 (pop up), hold 0.18..0.72, exit 0.72..1.0 (rise & fade)
          final double opacity;
          final double dy;
          final double scale;
          if (t < 0.18) {
            final u = Curves.easeOutBack.transform(t / 0.18);
            opacity = (t / 0.14).clamp(0.0, 1.0);
            dy = 10.0 * (1.0 - u);
            scale = 0.86 + 0.14 * u;
          } else if (t < 0.72) {
            opacity = 1.0;
            dy = 0.0;
            scale = 1.0;
          } else {
            final u = Curves.easeInCubic.transform((t - 0.72) / 0.28);
            opacity = (1.0 - u).clamp(0.0, 1.0);
            dy = -8.0 * u;
            scale = 1.0 - 0.04 * u;
          }

          return Opacity(
            opacity: opacity,
            child: Transform.translate(
              offset: Offset(0, dy),
              child: Transform.scale(scale: scale, child: child),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF28211C).withValues(alpha: 0.94)
                : Colors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _activeColor.withValues(alpha: 0.45),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: _activeColor.withValues(alpha: isDark ? 0.26 : 0.18),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_activeIcon, size: 14, color: _activeColor),
              const SizedBox(width: 5),
              Text(
                _activeText!,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: _activeColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Subtle breathing halo around the board tray during the endgame final
/// stretch (when <= 3 tiles remain out of place). Zero ticker work when idle.
class EndgameRimGlow extends StatefulWidget {
  final bool active;
  final Color color;
  final double borderRadius;
  final Widget child;

  const EndgameRimGlow({
    super.key,
    required this.active,
    required this.color,
    required this.borderRadius,
    required this.child,
  });

  @override
  State<EndgameRimGlow> createState() => _EndgameRimGlowState();
}

class _EndgameRimGlowState extends State<EndgameRimGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.active) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(EndgameRimGlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.active && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0.0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final v = Curves.easeInOutSine.transform(_pulse.value);
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.14 + 0.18 * v),
                blurRadius: 18 + 10 * v,
                spreadRadius: 1.0 + 1.5 * v,
              ),
            ],
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Smooth vertical micro-roll counter for integer HUD values (like MOVES).
class RollingCounterText extends StatelessWidget {
  final int value;
  final TextStyle style;
  final bool animate;

  const RollingCounterText({
    super.key,
    required this.value,
    required this.style,
    this.animate = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!animate) {
      return Text('$value', style: style, maxLines: 1, softWrap: false);
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 120),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) {
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.28),
              end: Offset.zero,
            ).animate(anim),
            child: child,
          ),
        );
      },
      child: Text(
        '$value',
        key: ValueKey<int>(value),
        style: style,
        maxLines: 1,
        softWrap: false,
      ),
    );
  }
}

