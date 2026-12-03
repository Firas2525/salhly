import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

enum OccasionType {
  none,
  newYear,
  ramadan,
  eid,
  winter,
  celebration,
  customPng,
}

class OccasionConfig {
  final OccasionType type;
  final String rawTitle;
  final String desc;
  final String imageUrl;
  final int? particleCount;

  const OccasionConfig({
    required this.type,
    required this.rawTitle,
    required this.desc,
    required this.imageUrl,
    this.particleCount,
  });

  bool get isActive => type != OccasionType.none;

  bool get hasCustomImage => imageUrl.trim().isNotEmpty;

  static int? _parseParticleCount(String rawDesc) {
    final trimmed = rawDesc.trim();
    if (trimmed.isEmpty) return null;

    // Normalize Arabic-Indic (٠-٩) and Persian (۰-۹) digits to Western digits
    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    const persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    var normalized = trimmed;
    for (int i = 0; i < 10; i++) {
      normalized = normalized
          .replaceAll(arabicDigits[i], '$i')
          .replaceAll(persianDigits[i], '$i');
    }

    final match = RegExp(r'\d+').firstMatch(normalized);
    if (match == null) return null;
    return int.tryParse(match.group(0)!);
  }

  static String _norm(String value) {
    return value
        .replaceAll('إ', 'ا')
        .replaceAll('أ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .trim()
        .toLowerCase();
  }

  factory OccasionConfig.fromAppearance({
    required String title,
    required String desc,
    required String imageUrl,
  }) {
    final normalized = _norm(title);
    final cleanImage = imageUrl.trim();

    if (normalized == 'off' ||
        normalized == 'none' ||
        normalized == 'false' ||
        normalized == '0') {
      return OccasionConfig(
        type: OccasionType.none,
        rawTitle: title.trim(),
        desc: desc.trim(),
        imageUrl: cleanImage,
      );
    }

    OccasionType detected = OccasionType.none;

    if (normalized.contains('new_year') ||
        normalized.contains('newyear') ||
        normalized.contains('new year') ||
        normalized.contains('christmas') ||
        normalized.contains('راس السنه') ||
        normalized.contains('سنه جديده') ||
        normalized.contains('عام جديد') ||
        normalized.contains('ميلاد')) {
      detected = OccasionType.newYear;
    } else if (normalized.contains('ramadan') ||
        normalized.contains('رمضان') ||
        normalized.contains('فانوس')) {
      detected = OccasionType.ramadan;
    } else if (normalized.contains('eid') ||
        normalized.contains('عيد') ||
        normalized.contains('الفطر') ||
        normalized.contains('الاضحي') ||
        normalized.contains('اضحي')) {
      detected = OccasionType.eid;
    } else if (normalized.contains('winter') ||
        normalized.contains('snow') ||
        normalized.contains('شتاء') ||
        normalized.contains('ثلج')) {
      detected = OccasionType.winter;
    } else if (normalized.contains('celebration') ||
        normalized.contains('occasion') ||
        normalized.contains('party') ||
        normalized.contains('احتفال') ||
        normalized.contains('مناسبه') ||
        normalized.contains('تهنئه')) {
      detected = OccasionType.celebration;
    } else if (cleanImage.isNotEmpty) {
      // If admin uploaded a transparent PNG image (e.g. tree, crescent, star),
      // automatically enable continuous falling PNG mode even without a special keyword!
      detected = OccasionType.customPng;
    }

    return OccasionConfig(
      type: detected,
      rawTitle: title.trim(),
      desc: desc.trim(),
      imageUrl: cleanImage,
      particleCount: _parseParticleCount(desc),
    );
  }
}

// =============================================================================
// 1. Continuous Seamless Ambient Overlay (Supports Custom Falling PNG + Themes)
// =============================================================================

class _AmbientParticle {
  final double x; // 0..1 horizontal origin
  final double initialProgress; // 0..1 vertical phase offset
  final double speed; // full screen cycles per second
  final double size; // px
  final double swayAmp; // horizontal drift px
  final double swayFreq; // oscillation speed rad/s
  final double phase; // initial sine phase
  final double rotationSpeed; // rad/s
  final double opacity; // depth opacity 0.45..0.92
  final Color color;
  final int shape; // 0=confetti, 1=snow/sparkle, 2=star, 3=balloon

  const _AmbientParticle({
    required this.x,
    required this.initialProgress,
    required this.speed,
    required this.size,
    required this.swayAmp,
    required this.swayFreq,
    required this.phase,
    required this.rotationSpeed,
    required this.opacity,
    required this.color,
    required this.shape,
  });
}

class SeasonalAtmosphereOverlay extends StatefulWidget {
  final OccasionConfig occasion;

  const SeasonalAtmosphereOverlay({
    super.key,
    required this.occasion,
  });

  @override
  State<SeasonalAtmosphereOverlay> createState() =>
      _SeasonalAtmosphereOverlayState();
}

class _SeasonalAtmosphereOverlayState extends State<SeasonalAtmosphereOverlay>
    with SingleTickerProviderStateMixin {
  Ticker? _ticker;
  double _elapsedSeconds = 0.0;
  late List<_AmbientParticle> _particles;

  ui.Image? _customUiImage;
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;
  String _loadedImageUrl = '';

  @override
  void initState() {
    super.initState();
    _particles = _generateParticles(
      widget.occasion.type,
      hasCustomImage: widget.occasion.hasCustomImage,
      customCount: widget.occasion.particleCount,
    );
    _resolveCustomImageIfNeeded(widget.occasion.imageUrl);
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant SeasonalAtmosphereOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    final typeChanged = oldWidget.occasion.type != widget.occasion.type;
    final imgChanged = oldWidget.occasion.imageUrl != widget.occasion.imageUrl;
    final countChanged =
        oldWidget.occasion.particleCount != widget.occasion.particleCount;

    if (typeChanged || imgChanged || countChanged) {
      _particles = _generateParticles(
        widget.occasion.type,
        hasCustomImage: widget.occasion.hasCustomImage,
        customCount: widget.occasion.particleCount,
      );
    }
    if (imgChanged) {
      _resolveCustomImageIfNeeded(widget.occasion.imageUrl);
    }
    _syncTicker();
  }

  void _syncTicker() {
    if (widget.occasion.isActive) {
      _ticker ??= createTicker((elapsed) {
        if (!mounted) return;
        setState(() {
          _elapsedSeconds = elapsed.inMicroseconds / 1000000.0;
        });
      });
      if (!_ticker!.isActive) {
        _ticker!.start();
      }
    } else {
      _ticker?.stop();
    }
  }

  void _clearImageListener() {
    if (_imageStream != null && _imageListener != null) {
      _imageStream!.removeListener(_imageListener!);
    }
    _imageStream = null;
    _imageListener = null;
  }

  void _resolveCustomImageIfNeeded(String url) {
    final trimmed = url.trim();
    if (trimmed == _loadedImageUrl) return;
    _clearImageListener();
    _loadedImageUrl = trimmed;

    if (trimmed.isEmpty) {
      _customUiImage = null;
      return;
    }

    final provider = CachedNetworkImageProvider(trimmed);
    final stream = provider.resolve(const ImageConfiguration());
    final listener = ImageStreamListener(
      (ImageInfo info, bool synchronousCall) {
        if (!mounted) return;
        setState(() {
          _customUiImage = info.image;
        });
      },
      onError: (_, __) {
        if (!mounted) return;
        setState(() {
          _customUiImage = null;
        });
      },
    );
    _imageStream = stream;
    _imageListener = listener;
    stream.addListener(listener);
  }

  @override
  void dispose() {
    _clearImageListener();
    _ticker?.dispose();
    super.dispose();
  }

  List<_AmbientParticle> _generateParticles(
    OccasionType type, {
    required bool hasCustomImage,
    int? customCount,
  }) {
    final rng = math.Random(107 + type.index * 31);

    // Light, airy, tasteful particle density when rendering a custom PNG
    if (hasCustomImage) {
      final count = (customCount ?? 10).clamp(0, 40);
      if (count == 0) return const [];
      return List.generate(count, (i) {
        final depth = rng.nextDouble(); // 0 = far/small, 1 = close/larger
        return _AmbientParticle(
          x: (i + 0.2 + rng.nextDouble() * 0.6) / count,
          initialProgress: rng.nextDouble(),
          speed: 0.048 + depth * 0.052, // gentle peaceful continuous fall
          size: 18.0 + depth * 14.0, // 18px..32px tasteful PNG size
          swayAmp: 10.0 + rng.nextDouble() * 14.0,
          swayFreq: 0.65 + rng.nextDouble() * 0.8,
          phase: rng.nextDouble() * math.pi * 2,
          rotationSpeed: (rng.nextDouble() - 0.5) * 0.8,
          opacity: 0.44 + depth * 0.34,
          color: Colors.white,
          shape: 0,
        );
      });
    }

    final List<Color> palette;
    int count;

    switch (type) {
      case OccasionType.winter:
        palette = const [
          Color(0xFFFFFFFF),
          Color(0xFFF0F9FF),
          Color(0xFFE0F2FE),
        ];
        count = 22;
        break;
      case OccasionType.newYear:
        palette = const [
          Color(0xFFFBBF24),
          Color(0xFF38BDF8),
          Color(0xFFF43F5E),
          Color(0xFF34D399),
          Color(0xFFA78BFA),
          Color(0xFFFFFFFF),
        ];
        count = 18;
        break;
      case OccasionType.ramadan:
        palette = const [
          Color(0xFFFDE68A),
          Color(0xFFFBBF24),
          Color(0xFFF59E0B),
          Color(0xFFFFFFFF),
        ];
        count = 15;
        break;
      case OccasionType.eid:
        palette = const [
          Color(0xFFFBBF24),
          Color(0xFF10B981),
          Color(0xFF38BDF8),
          Color(0xFFF472B6),
          Color(0xFFA78BFA),
        ];
        count = 16;
        break;
      case OccasionType.celebration:
      case OccasionType.customPng:
      case OccasionType.none:
        palette = const [
          Color(0xFFFBBF24),
          Color(0xFF60A5FA),
          Color(0xFF34D399),
          Color(0xFFF472B6),
        ];
        count = 16;
        break;
    }

    final finalCount = (customCount ?? count).clamp(0, 60);
    if (finalCount == 0) return const [];

    return List.generate(finalCount, (i) {
      final depth = rng.nextDouble();
      int shape = 0;
      if (type == OccasionType.winter) {
        shape = 1;
      } else if (type == OccasionType.ramadan) {
        shape = i % 2 == 0 ? 2 : 1;
      } else if (type == OccasionType.eid) {
        shape = i % 6 == 0 ? 3 : (i % 2 == 0 ? 0 : 2);
      } else {
        shape = i % 3 == 0 ? 2 : 0;
      }

      return _AmbientParticle(
        x: rng.nextDouble(),
        initialProgress: rng.nextDouble(),
        speed: type == OccasionType.winter
            ? (0.042 + depth * 0.052) // slow peaceful snowfall
            : (0.06 + depth * 0.075),
        size: shape == 3
            ? (13.0 + depth * 7.0)
            : (type == OccasionType.winter
                ? (2.6 + depth * 4.4)
                : (5.0 + depth * 5.0)),
        swayAmp: 10.0 + rng.nextDouble() * 20.0,
        swayFreq: 0.8 + rng.nextDouble() * 1.1,
        phase: rng.nextDouble() * math.pi * 2,
        rotationSpeed: (rng.nextDouble() - 0.5) * 2.4,
        opacity: 0.45 + depth * 0.42,
        color: palette[i % palette.length],
        shape: shape,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.occasion.isActive) return const SizedBox.shrink();

    return IgnorePointer(
      ignoring: true,
      child: CustomPaint(
        size: Size.infinite,
        painter: _AmbientSeasonalPainter(
          type: widget.occasion.type,
          particles: _particles,
          elapsedSeconds: _elapsedSeconds,
          topSafePadding: MediaQuery.of(context).padding.top,
          customImage: _customUiImage,
        ),
      ),
    );
  }
}

class _AmbientSeasonalPainter extends CustomPainter {
  final OccasionType type;
  final List<_AmbientParticle> particles;
  final double elapsedSeconds;
  final double topSafePadding;
  final ui.Image? customImage;

  _AmbientSeasonalPainter({
    required this.type,
    required this.particles,
    required this.elapsedSeconds,
    required this.topSafePadding,
    required this.customImage,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Subtle Top-Edge Seasonal Header Garland / Lanterns
    if (type == OccasionType.ramadan) {
      _drawRamadanLanterns(canvas, size);
    } else if (type == OccasionType.newYear || type == OccasionType.eid) {
      _drawFestiveStringLights(canvas, size);
    }

    // 2. Continuous Seamless Particles (Custom PNG if uploaded, else native shapes)
    for (final p in particles) {
      final cycle = (p.initialProgress + elapsedSeconds * p.speed) % 1.0;
      final px = p.x * size.width +
          math.sin(elapsedSeconds * p.swayFreq + p.phase) * p.swayAmp;

      // Soft vertical fade near the very top & very bottom edges for seamless entry/exit
      double edgeFade = 1.0;
      if (cycle < 0.08) {
        edgeFade = cycle / 0.08;
      } else if (cycle > 0.88) {
        edgeFade = (1.0 - cycle) / 0.12;
      }
      final alpha = (p.opacity * edgeFade).clamp(0.0, 1.0);
      if (alpha <= 0.01) continue;

      double py;
      if (customImage == null && p.shape == 3) {
        // Balloons drift gently upward
        py = size.height + 36 - cycle * (size.height + 72);
      } else {
        // Everything else falls gently downward
        py = -44 + cycle * (size.height + 88);
      }

      canvas.save();
      canvas.translate(px, py);

      if (customImage != null) {
        final angle = math.sin(elapsedSeconds * p.swayFreq + p.phase) * 0.25 +
            elapsedSeconds * p.rotationSpeed * 0.35;
        canvas.rotate(angle);

        final src = Rect.fromLTWH(
          0,
          0,
          customImage!.width.toDouble(),
          customImage!.height.toDouble(),
        );
        final aspect = customImage!.width / math.max(1, customImage!.height);
        final drawW = aspect >= 1.0 ? p.size : p.size * aspect;
        final drawH = aspect >= 1.0 ? p.size / aspect : p.size;
        final dst = Rect.fromCenter(
          center: Offset.zero,
          width: drawW,
          height: drawH,
        );
        final paint = Paint()
          ..color = Color.fromRGBO(255, 255, 255, alpha)
          ..filterQuality = FilterQuality.medium;
        canvas.drawImageRect(customImage!, src, dst, paint);
      } else {
        final paint = Paint()
          ..color = p.color.withOpacity(alpha)
          ..style = PaintingStyle.fill;

        if (p.shape == 0) {
          // Tumbling confetti ribbon
          final angle = elapsedSeconds * p.rotationSpeed + p.phase;
          final flipScale = math.cos(angle * 1.9).abs().clamp(0.25, 1.0);
          canvas.rotate(angle);
          canvas.scale(1.0, flipScale);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset.zero,
                width: p.size * 1.25,
                height: p.size * 0.62,
              ),
              const Radius.circular(2),
            ),
            paint,
          );
        } else if (p.shape == 1) {
          if (type == OccasionType.winter) {
            _drawSnowFlurry(canvas, p.size, p.color, alpha);
          } else {
            final glow = Paint()..color = p.color.withOpacity(alpha * 0.3);
            canvas.drawCircle(Offset.zero, p.size * 0.85, glow);
            canvas.drawCircle(Offset.zero, p.size * 0.4, paint);
          }
        } else if (p.shape == 2) {
          final twinkle =
              (0.55 + 0.45 * math.sin(elapsedSeconds * 4.5 + p.phase))
                  .clamp(0.25, 1.0);
          paint.color = p.color.withOpacity((alpha * twinkle).clamp(0.0, 1.0));
          canvas.rotate(elapsedSeconds * p.rotationSpeed * 0.35);
          _drawFourPointStar(canvas, p.size * 0.9, paint);
        } else if (p.shape == 3) {
          _drawBalloon(canvas, p.size, p.color, alpha);
        }
      }

      canvas.restore();
    }
  }

  void _drawRamadanLanterns(Canvas canvas, Size size) {
    final sway = math.sin(elapsedSeconds * 1.4) * 0.055;
    final yStart = topSafePadding;
    final cordPaint = Paint()
      ..color = const Color(0xFFFDE68A).withOpacity(0.75)
      ..strokeWidth = 1.2;

    final specs = [
      (x: size.width * 0.34, len: 30.0, scale: 0.76, dir: 1.0),
      (x: size.width * 0.44, len: 40.0, scale: 0.84, dir: -0.7),
      (x: size.width * 0.54, len: 26.0, scale: 0.72, dir: -1.0),
    ];

    for (final s in specs) {
      canvas.save();
      canvas.translate(s.x, yStart);
      canvas.rotate(sway * s.dir);

      canvas.drawLine(Offset.zero, Offset(0, s.len), cordPaint);

      final pulse = 0.2 + 0.08 * math.sin(elapsedSeconds * 2.8 + s.x);
      final glowPaint = Paint()
        ..color = const Color(0xFFFBBF24).withOpacity(pulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
      canvas.drawCircle(Offset(0, s.len + 12 * s.scale), 15 * s.scale, glowPaint);

      canvas.translate(0, s.len);
      canvas.scale(s.scale);

      final gold = Paint()..color = const Color(0xFFF59E0B);
      final warmCore = Paint()..color = const Color(0xFFFEF3C7);
      final frame = Paint()
        ..color = const Color(0xFFD97706)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;

      canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(-7, 6)
          ..lineTo(7, 6)
          ..close(),
        gold,
      );
      final body = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-6, 6, 12, 14),
        const Radius.circular(3),
      );
      canvas.drawRRect(body, warmCore);
      canvas.drawRRect(body, frame);
      canvas.drawPath(
        Path()
          ..moveTo(-5, 20)
          ..lineTo(5, 20)
          ..lineTo(0, 26)
          ..close(),
        gold,
      );

      canvas.restore();
    }
  }

  void _drawFestiveStringLights(Canvas canvas, Size size) {
    final yBase = topSafePadding + 4;
    final wirePaint = Paint()
      ..color = Colors.white.withOpacity(0.35)
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;

    const bulbCount = 9;
    final path = Path()..moveTo(0, yBase);
    for (int i = 0; i < bulbCount; i++) {
      final x1 = (i + 0.5) * (size.width / bulbCount);
      final x2 = (i + 1.0) * (size.width / bulbCount);
      path.quadraticBezierTo(x1, yBase + 13, x2, yBase + 2);
    }
    canvas.drawPath(path, wirePaint);

    final bulbColors = type == OccasionType.eid
        ? const [
            Color(0xFFFBBF24),
            Color(0xFF34D399),
            Color(0xFFFEF08A),
            Color(0xFF38BDF8),
          ]
        : const [
            Color(0xFFFBBF24),
            Color(0xFFF43F5E),
            Color(0xFF34D399),
            Color(0xFF60A5FA),
            Color(0xFFFFFFFF),
          ];

    for (int i = 0; i < bulbCount; i++) {
      final bx = (i + 0.5) * (size.width / bulbCount);
      final by = yBase + 10;
      final twinkle =
          (0.5 + 0.5 * math.sin(elapsedSeconds * 3.2 + i * 1.1)).clamp(0.3, 1.0);
      final c = bulbColors[i % bulbColors.length];

      final glow = Paint()
        ..color = c.withOpacity(0.38 * twinkle)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      canvas.drawCircle(Offset(bx, by), 5.5, glow);

      final bulb = Paint()..color = c.withOpacity(0.95 * twinkle);
      canvas.drawCircle(Offset(bx, by), 2.7, bulb);
    }
  }

  void _drawFourPointStar(Canvas canvas, double r, Paint paint) {
    final path = Path();
    final inner = r * 0.32;
    for (int i = 0; i < 8; i++) {
      final radius = i.isEven ? r : inner;
      final angle = (i * math.pi) / 4;
      final x = math.cos(angle) * radius;
      final y = math.sin(angle) * radius;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawSnowFlurry(Canvas canvas, double r, Color color, double alpha) {
    // Soft icy halo — stays visible over both blue header and light body
    final outerHalo = Paint()
      ..color = const Color(0xFF93C5FD).withOpacity((alpha * 0.34).clamp(0.0, 1.0))
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, math.max(1.2, r * 0.45));
    canvas.drawCircle(Offset.zero, r * 1.05, outerHalo);

    // Fluffy soft snow body
    final body = Paint()
      ..color = color.withOpacity((alpha * 0.88).clamp(0.0, 1.0))
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, math.max(0.6, r * 0.22));
    canvas.drawCircle(Offset.zero, r * 0.72, body);

    // Bright pure white snow core
    final core = Paint()
      ..color = Colors.white.withOpacity(alpha.clamp(0.0, 1.0));
    canvas.drawCircle(Offset.zero, r * 0.42, core);
  }

  void _drawBalloon(Canvas canvas, double r, Color color, double alpha) {
    final bodyPaint = Paint()..color = color.withOpacity(0.8 * alpha);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 1.4, height: r * 1.7),
      bodyPaint,
    );
    final shine = Paint()..color = Colors.white.withOpacity(0.38 * alpha);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-r * 0.25, -r * 0.3),
        width: r * 0.3,
        height: r * 0.5,
      ),
      shine,
    );
    final stringPaint = Paint()
      ..color = Colors.white.withOpacity(0.6 * alpha)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(0, r * 0.85)
        ..quadraticBezierTo(3.5, r * 1.3, -2.5, r * 1.8),
      stringPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _AmbientSeasonalPainter oldDelegate) => true;
}

// =============================================================================
// 2. Logo Seasonal Decorator (Dresses the App Logo with Crescent, Tree, Snow...)
// =============================================================================

class OccasionLogoDecorator extends StatefulWidget {
  final OccasionConfig occasion;
  final Widget child;

  const OccasionLogoDecorator({
    super.key,
    required this.occasion,
    required this.child,
  });

  @override
  State<OccasionLogoDecorator> createState() => _OccasionLogoDecoratorState();
}

class _OccasionLogoDecoratorState extends State<OccasionLogoDecorator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    if (widget.occasion.isActive) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant OccasionLogoDecorator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.occasion.isActive && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.occasion.isActive && _pulseController.isAnimating) {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.occasion.isActive) return widget.child;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        widget.child,
        Positioned(
          top: 4,
          left: -4,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _pulseController,
              builder: (context, _) {
                final t = _pulseController.value;
                final angle = math.sin(t * math.pi) * 0.1 - 0.05;
                final scale = 0.94 + 0.1 * t;
                return Transform.rotate(
                  angle: angle,
                  child: Transform.scale(
                    scale: scale,
                    child: _buildCharm(),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCharm() {
    // If admin uploaded a PNG, perch a crisp miniature of it gracefully on the logo!
    if (widget.occasion.hasCustomImage) {
      return SizedBox(
        width: 28,
        height: 28,
        child: CachedNetworkImage(
          imageUrl: widget.occasion.imageUrl,
          fit: BoxFit.contain,
          errorWidget: (_, __, ___) => _buildVectorCharm(),
        ),
      );
    }
    return _buildVectorCharm();
  }

  Widget _buildVectorCharm() {
    switch (widget.occasion.type) {
      case OccasionType.ramadan:
        return const SizedBox(
          width: 28,
          height: 28,
          child: CustomPaint(painter: _LogoCrescentPainter()),
        );
      case OccasionType.newYear:
        return const SizedBox(
          width: 28,
          height: 28,
          child: CustomPaint(painter: _LogoTreePainter()),
        );
      case OccasionType.winter:
        return Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.22),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.ac_unit_rounded,
            color: Colors.white,
            size: 19,
          ),
        );
      case OccasionType.eid:
        return const Icon(
          Icons.auto_awesome_rounded,
          color: Color(0xFFFDE68A),
          size: 24,
        );
      case OccasionType.celebration:
      case OccasionType.customPng:
      case OccasionType.none:
        return const Icon(
          Icons.stars_rounded,
          color: Color(0xFFFBBF24),
          size: 23,
        );
    }
  }
}

class _LogoCrescentPainter extends CustomPainter {
  const _LogoCrescentPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final r = size.width * 0.4;

    // Soft golden halo
    final glow = Paint()
      ..color = const Color(0xFFFBBF24).withOpacity(0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawCircle(center, r, glow);

    // Crisp crescent using Path.combine
    final outer = Path()..addOval(Rect.fromCircle(center: center, radius: r));
    final inner = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(center.dx + r * 0.38, center.dy - r * 0.14),
          radius: r * 0.84,
        ),
      );
    final crescent = Path.combine(PathOperation.difference, outer, inner);
    canvas.drawPath(crescent, Paint()..color = const Color(0xFFFDE68A));

    // Tiny companion star
    final starCenter = Offset(center.dx + r * 0.55, center.dy - r * 0.1);
    final starPaint = Paint()..color = Colors.white;
    final star = Path();
    const sr = 3.2;
    for (int i = 0; i < 8; i++) {
      final rad = i.isEven ? sr : sr * 0.35;
      final a = i * math.pi / 4;
      final pt = Offset(
        starCenter.dx + math.cos(a) * rad,
        starCenter.dy + math.sin(a) * rad,
      );
      if (i == 0) {
        star.moveTo(pt.dx, pt.dy);
      } else {
        star.lineTo(pt.dx, pt.dy);
      }
    }
    star.close();
    canvas.drawPath(star, starPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LogoTreePainter extends CustomPainter {
  const _LogoTreePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Trunk
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.43, h * 0.78, w * 0.14, h * 0.18),
        const Radius.circular(1.5),
      ),
      Paint()..color = const Color(0xFF92400E),
    );

    // Pine tree layers
    final green = Paint()..color = const Color(0xFF10B981);
    final darkGreen = Paint()..color = const Color(0xFF059669);

    canvas.drawPath(
      Path()
        ..moveTo(w * 0.5, h * 0.42)
        ..lineTo(w * 0.12, h * 0.80)
        ..lineTo(w * 0.88, h * 0.80)
        ..close(),
      darkGreen,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.5, h * 0.18)
        ..lineTo(w * 0.22, h * 0.56)
        ..lineTo(w * 0.78, h * 0.56)
        ..close(),
      green,
    );

    // Golden topper star
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.14),
      3.0,
      Paint()..color = const Color(0xFFFBBF24),
    );

    // Tiny ornaments
    canvas.drawCircle(
      Offset(w * 0.42, h * 0.50),
      1.6,
      Paint()..color = const Color(0xFFF43F5E),
    );
    canvas.drawCircle(
      Offset(w * 0.58, h * 0.65),
      1.6,
      Paint()..color = const Color(0xFFFBBF24),
    );
    canvas.drawCircle(
      Offset(w * 0.36, h * 0.70),
      1.6,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
