import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';

class NetworkAnimationPainter extends CustomPainter {
  final double timelineValue;
  final double pulsePhase;

  const NetworkAnimationPainter({
    required this.timelineValue,
    required this.pulsePhase,
  });

  // Apple-style deep obsidian & midnight sapphire palette
  static const Color deepObsidian = Color(0xFF04061C);
  static const Color midnightNavy = Color(0xFF0B0B45);
  static const Color royalSapphire = Color(0xFF151E6E);
  static const Color iceBlue = Color(0xFF8BA7FF);
  static const Color specularCyan = Color(0xFF66D9E8);

  double _interval(double begin, double end, {Curve curve = Curves.easeInOut}) {
    if (timelineValue <= begin) return 0.0;
    if (timelineValue >= end) return 1.0;
    final t = (timelineValue - begin) / (end - begin);
    return curve.transform(t.clamp(0.0, 1.0));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shortestSide = size.shortestSide;
    final isCompact = size.height < 500;
    final isTabletOrDesktop = shortestSide >= 600;

    // Emblem center sits slightly above vertical midpoint to balance typography below
    final emblemCenter = Offset(
      size.width * 0.5,
      size.height * (isCompact ? 0.36 : 0.41),
    );

    final double emblemSize = isCompact
        ? 92.0
        : isTabletOrDesktop
        ? (shortestSide * 0.22).clamp(130.0, 180.0)
        : (shortestSide * 0.32).clamp(112.0, 148.0);

    // 1. Deep Apple-style radial spotlight background
    _paintAtmosphericStage(canvas, rect, emblemCenter, shortestSide);

    // 2. 3D Glassmorphic Emblem Shard Convergence & Metallic Sheen
    _paintGlassmorphicEmblem(canvas, emblemCenter, emblemSize);
  }

  void _paintAtmosphericStage(
      Canvas canvas,
      Rect rect,
      Offset center,
      double shortestSide,
      ) {
    // Base midnight gradient
    final bgPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, -0.18),
        radius: 1.1,
        colors: const [
          royalSapphire,
          midnightNavy,
          deepObsidian,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // Ambient volumetric backlight behind the emblem
    final backlightProgress = _interval(0.05, 0.55, curve: Curves.easeOutCubic);
    if (backlightProgress > 0.0) {
      final glowRadius = shortestSide * (0.28 + 0.06 * backlightProgress);
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            specularCyan.withValues(alpha: 0.20 * backlightProgress),
            iceBlue.withValues(alpha: 0.10 * backlightProgress),
            Colors.transparent,
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: glowRadius));
      canvas.drawCircle(center, glowRadius, glowPaint);
    }

    // Subtle 3D glassmorphic floor reflection ellipse beneath the 'U' shield
    final pedestalFade = _interval(0.32, 0.70, curve: Curves.easeOut);
    if (pedestalFade > 0.0) {
      final floorCenter = Offset(center.dx, center.dy + shortestSide * 0.16);
      final floorRect = Rect.fromCenter(
        center: floorCenter,
        width: shortestSide * 0.34 * pedestalFade,
        height: shortestSide * 0.035,
      );
      final floorPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            specularCyan.withValues(alpha: 0.22 * pedestalFade),
            iceBlue.withValues(alpha: 0.06 * pedestalFade),
            Colors.transparent,
          ],
        ).createShader(floorRect);
      canvas.drawOval(floorRect, floorPaint);
    }
  }

  void _paintGlassmorphicEmblem(
      Canvas canvas,
      Offset center,
      double emblemSize,
      ) {
    final box = Rect.fromCenter(
      center: center,
      width: emblemSize,
      height: emblemSize,
    );

    // Build the 5 precision geometric shards of the UniversTree logo
    final shards = _buildLogoShards(box);

    // Phase A: Shard Convergence (0.0 -> 0.44)
    // Phase B: Lock & Solidification (0.36 -> 0.58)
    final solidify = _interval(0.36, 0.56, curve: Curves.easeInOutCubic);

    // Phase C: Sweeping Metallic Sheen (0.48 -> 0.82)
    final sheenProgress = _interval(0.48, 0.82, curve: Curves.easeInOutQuart);

    // Subtle 3D floating scale after assembly
    final floatScale = 1.0 + 0.025 * _interval(0.45, 0.90, curve: Curves.easeOutBack);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(floatScale);
    canvas.translate(-center.dx, -center.dy);

    // 1. Soft 3D drop shadow behind the assembled emblem
    if (solidify > 0.05) {
      final fullPath = Path();
      for (final s in shards) {
        fullPath.addPath(s.path, Offset.zero);
      }
      final shadowPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.42 * solidify)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14.0);
      canvas.drawPath(fullPath.shift(const Offset(0, 8)), shadowPaint);
    }

    // 2. Render each converging 3D Glass Shard
    for (final shard in shards) {
      final p = _interval(
        shard.startTime,
        shard.endTime,
        curve: Curves.easeOutCubic,
      );
      if (p <= 0.0) continue;

      final inv = 1.0 - p;
      final offset = Offset(
        shard.entryOffset.dx * emblemSize * inv,
        shard.entryOffset.dy * emblemSize * inv,
      );
      final scale = shard.initialScale + (1.0 - shard.initialScale) * p;

      canvas.save();
      // Scale and translate relative to shard's own focal point
      final bounds = shard.path.getBounds();
      final pivot = bounds.center;
      canvas.translate(pivot.dx + offset.dx, pivot.dy + offset.dy);
      canvas.scale(scale);
      canvas.rotate(shard.initialRotation * inv);
      canvas.translate(-pivot.dx, -pivot.dy);

      // A. Translucent Glass Body (morphs from frosted cyan-glass to pure crisp white)
      final glassShader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(
            Colors.white.withValues(alpha: 0.85),
            Colors.white,
            solidify,
          )!,
          Color.lerp(
            iceBlue.withValues(alpha: 0.35),
            const Color(0xFFEAF0FF),
            solidify,
          )!,
        ],
      ).createShader(bounds);

      final fillPaint = Paint()
        ..shader = glassShader
        ..style = PaintingStyle.fill
        ..isAntiAlias = true;

      // Apply overall shard entrance opacity
      final shardOpacity = (p * 1.25).clamp(0.0, 1.0);
      if (shardOpacity < 1.0) {
        canvas.saveLayer(
          bounds.inflate(20),
          Paint()..color = Colors.white.withValues(alpha: shardOpacity),
        );
      }

      // Inner cyan refraction bloom while in glass shard state
      if (solidify < 0.95) {
        final refractionAlpha = (1.0 - solidify) * 0.45 * shardOpacity;
        final glowPaint = Paint()
          ..color = specularCyan.withValues(alpha: refractionAlpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
        canvas.drawPath(shard.path, glowPaint);
      }

      canvas.drawPath(shard.path, fillPaint);

      // B. Crisp Glassmorphic Bevel Rim (fades into subtle 3D edge highlight)
      final rimAlpha =
          ((1.0 - solidify) * 0.85 + 0.25 * solidify) * shardOpacity;
      final rimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35
        ..isAntiAlias = true
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: rimAlpha),
            specularCyan.withValues(alpha: rimAlpha * 0.7),
          ],
        ).createShader(bounds);
      canvas.drawPath(shard.path, rimPaint);

      if (shardOpacity < 1.0) {
        canvas.restore();
      }
      canvas.restore();
    }

    // 3. Sweeping Apple-Style Metallic Light Sheen across the unified emblem
    if (sheenProgress > 0.0 && sheenProgress < 1.0) {
      final unifiedPath = Path();
      for (final s in shards) {
        unifiedPath.addPath(s.path, Offset.zero);
      }

      canvas.save();
      canvas.clipPath(unifiedPath);

      final sweepTravel = -1.2 + (sheenProgress * 3.4);
      final sheenPaint = Paint()
        ..blendMode = BlendMode.srcATop
        ..shader = LinearGradient(
          begin: Alignment(sweepTravel - 0.55, -0.8),
          end: Alignment(sweepTravel + 0.55, 0.8),
          colors: [
            Colors.white.withValues(alpha: 0.0),
            specularCyan.withValues(alpha: 0.45),
            Colors.white.withValues(alpha: 0.95),
            iceBlue.withValues(alpha: 0.45),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.35, 0.50, 0.65, 1.0],
        ).createShader(box);

      canvas.drawRect(box.inflate(10), sheenPaint);
      canvas.restore();
    }

    // 4. Subtle Harmonic Lock Ring when the shards click together (around 0.40)
    final lockFlash = _interval(0.36, 0.68, curve: Curves.easeOutQuart);
    if (lockFlash > 0.0 && lockFlash < 1.0) {
      final ringRadius = emblemSize * (0.42 + 0.48 * lockFlash);
      final ringAlpha = (1.0 - lockFlash) * 0.35;
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * (1.0 - lockFlash * 0.5)
        ..color = specularCyan.withValues(alpha: ringAlpha);
      canvas.drawCircle(center, ringRadius, ringPaint);
    }

    canvas.restore();
  }

  /// Constructs the exact UniversTree logo geometry split into 5 precision shards
  /// that converge from 3D space into the final emblem.
  List<_LogoShard> _buildLogoShards(Rect box) {
    final l = box.left;
    final t = box.top;
    final w = box.width;
    final h = box.height;

    PointOffset pt(double nx, double ny) => Offset(l + nx * w, t + ny * h);

    // Complete 'U' Shield Outer Silhouette
    final shieldOuter = Path()
      ..moveTo(l + w * 0.32, t + h * 0.395)
      ..lineTo(l + w * 0.71, t + h * 0.395)
      ..lineTo(l + w * 0.71, t + h * 0.67)
      ..quadraticBezierTo(
        l + w * 0.71,
        t + h * 0.865,
        l + w * 0.515,
        t + h * 0.865,
      )
      ..quadraticBezierTo(
        l + w * 0.32,
        t + h * 0.865,
        l + w * 0.32,
        t + h * 0.67,
      )
      ..close();

    final leftCutout = Path()
      ..moveTo(l + w * 0.415, t + h * 0.46)
      ..lineTo(l + w * 0.468, t + h * 0.46)
      ..lineTo(l + w * 0.468, t + h * 0.765)
      ..quadraticBezierTo(
        l + w * 0.415,
        t + h * 0.75,
        l + w * 0.415,
        t + h * 0.67,
      )
      ..close();

    final rightCutout = Path()
      ..moveTo(l + w * 0.562, t + h * 0.46)
      ..lineTo(l + w * 0.615, t + h * 0.46)
      ..lineTo(l + w * 0.615, t + h * 0.67)
      ..quadraticBezierTo(
        l + w * 0.615,
        t + h * 0.75,
        l + w * 0.562,
        t + h * 0.765,
      )
      ..close();

    final fullShield = Path.combine(
      PathOperation.difference,
      Path.combine(PathOperation.difference, shieldOuter, leftCutout),
      rightCutout,
    );

    // Slice the 'U' shield into 3 interlocking vertical glass shards
    final leftClip = Path()
      ..addRect(Rect.fromLTRB(l, t, l + w * 0.442, t + h));
    final centerClip = Path()
      ..addRect(Rect.fromLTRB(l + w * 0.440, t, l + w * 0.590, t + h));
    final rightClip = Path()
      ..addRect(Rect.fromLTRB(l + w * 0.588, t, l + w, t + h));

    final leftShieldShard =
    Path.combine(PathOperation.intersect, fullShield, leftClip);
    final centerShieldShard =
    Path.combine(PathOperation.intersect, fullShield, centerClip);
    final rightShieldShard =
    Path.combine(PathOperation.intersect, fullShield, rightClip);

    // Mortarboard Diamond Top + Skullcap Band
    final capCrown = Path()
      ..moveTo(pt(0.50, 0.14).dx, pt(0.50, 0.14).dy)
      ..lineTo(pt(0.88, 0.27).dx, pt(0.88, 0.27).dy)
      ..lineTo(pt(0.50, 0.35).dx, pt(0.50, 0.35).dy)
      ..lineTo(pt(0.16, 0.30).dx, pt(0.16, 0.30).dy)
      ..close();

    final capBand = Path()
      ..moveTo(pt(0.35, 0.325).dx, pt(0.35, 0.325).dy)
      ..lineTo(pt(0.68, 0.31).dx, pt(0.68, 0.31).dy)
      ..lineTo(pt(0.68, 0.382).dx, pt(0.68, 0.382).dy)
      ..lineTo(pt(0.35, 0.382).dx, pt(0.35, 0.382).dy)
      ..close();

    final fullCapShard = Path.combine(PathOperation.union, capCrown, capBand);

    // Tassel Shard
    final tasselShard = Path()
      ..addOval(
        Rect.fromCircle(center: pt(0.16, 0.305), radius: w * 0.016),
      )
      ..moveTo(pt(0.155, 0.32).dx, pt(0.155, 0.32).dy)
      ..quadraticBezierTo(
        pt(0.145, 0.39).dx,
        pt(0.145, 0.39).dy,
        pt(0.165, 0.43).dx,
        pt(0.165, 0.43).dy,
      )
      ..quadraticBezierTo(
        pt(0.15, 0.455).dx,
        pt(0.15, 0.455).dy,
        pt(0.125, 0.47).dx,
        pt(0.125, 0.47).dy,
      )
      ..lineTo(pt(0.15, 0.46).dx, pt(0.15, 0.46).dy)
      ..lineTo(pt(0.142, 0.48).dx, pt(0.142, 0.48).dy)
      ..quadraticBezierTo(
        pt(0.185, 0.44).dx,
        pt(0.185, 0.44).dy,
        pt(0.182, 0.395).dx,
        pt(0.182, 0.395).dy,
      )
      ..quadraticBezierTo(
        pt(0.175, 0.355).dx,
        pt(0.175, 0.355).dy,
        pt(0.162, 0.32).dx,
        pt(0.162, 0.32).dy,
      )
      ..close();

    return [
      _LogoShard(
        path: leftShieldShard,
        entryOffset: const Offset(-0.28, 0.16),
        initialScale: 0.72,
        initialRotation: -0.14,
        startTime: 0.02,
        endTime: 0.38,
      ),
      _LogoShard(
        path: rightShieldShard,
        entryOffset: const Offset(0.28, 0.16),
        initialScale: 0.72,
        initialRotation: 0.14,
        startTime: 0.05,
        endTime: 0.40,
      ),
      _LogoShard(
        path: centerShieldShard,
        entryOffset: const Offset(0.0, 0.32),
        initialScale: 0.68,
        initialRotation: 0.0,
        startTime: 0.08,
        endTime: 0.42,
      ),
      _LogoShard(
        path: fullCapShard,
        entryOffset: const Offset(0.0, -0.30),
        initialScale: 0.76,
        initialRotation: 0.06,
        startTime: 0.12,
        endTime: 0.44,
      ),
      _LogoShard(
        path: tasselShard,
        entryOffset: const Offset(-0.22, -0.18),
        initialScale: 0.65,
        initialRotation: 0.22,
        startTime: 0.18,
        endTime: 0.46,
      ),
    ];
  }

  @override
  bool shouldRepaint(covariant NetworkAnimationPainter oldDelegate) {
    return oldDelegate.timelineValue != timelineValue ||
        oldDelegate.pulsePhase != pulsePhase;
  }
}

typedef PointOffset = Offset;

class _LogoShard {
  final Path path;
  final Offset entryOffset;
  final double initialScale;
  final double initialRotation;
  final double startTime;
  final double endTime;

  const _LogoShard({
    required this.path,
    required this.entryOffset,
    required this.initialScale,
    required this.initialRotation,
    required this.startTime,
    required this.endTime,
  });
}