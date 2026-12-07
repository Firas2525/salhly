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
  rain,
  sun,
  wind,
  celebration,
  customPng,
}

enum OccasionTopBarStyle {
  auto,
  off,
  lights,
  ramadan,
  stars,
}

class _ParsedEffects {
  final int? particleCount;
  final double particleScale;
  final OccasionTopBarStyle topBarStyle;
  final List<Color>? lightColors;
  final double lightPower;
  final double glowStrength;
  final Color? glowColor;
  final bool? showBalloons;
  final bool? showRibbons;
  final bool? enableRain;
  final bool? enableSun;
  final bool? enableWind;
  final double windPower;
  final bool hasExplicitOptions;

  const _ParsedEffects({
    this.particleCount,
    this.particleScale = 1.0,
    this.topBarStyle = OccasionTopBarStyle.auto,
    this.lightColors,
    this.lightPower = 1.0,
    this.glowStrength = 0.0,
    this.glowColor,
    this.showBalloons,
    this.showRibbons,
    this.enableRain,
    this.enableSun,
    this.enableWind,
    this.windPower = 1.0,
    this.hasExplicitOptions = false,
  });
}

class OccasionConfig {
  final OccasionType type;
  final String rawTitle;
  final String desc;
  final String imageUrl;
  final int? particleCount;
  final double particleScale;
  final OccasionTopBarStyle topBarStyle;
  final List<Color>? lightColors;
  final double lightPower;
  final double glowStrength;
  final Color? glowColor;
  final bool? showBalloons;
  final bool? showRibbons;
  final bool? enableRain;
  final bool? enableSun;
  final bool? enableWind;
  final double windPower;

  const OccasionConfig({
    required this.type,
    required this.rawTitle,
    required this.desc,
    required this.imageUrl,
    this.particleCount,
    this.particleScale = 1.0,
    this.topBarStyle = OccasionTopBarStyle.auto,
    this.lightColors,
    this.lightPower = 1.0,
    this.glowStrength = 0.0,
    this.glowColor,
    this.showBalloons,
    this.showRibbons,
    this.enableRain,
    this.enableSun,
    this.enableWind,
    this.windPower = 1.0,
  });

  bool get isActive => type != OccasionType.none;

  bool get hasCustomImage => imageUrl.trim().isNotEmpty;

  bool get hasRain => enableRain ?? (type == OccasionType.rain);

  bool get hasSun => enableSun ?? (type == OccasionType.sun);

  bool get hasWind => enableWind ?? (type == OccasionType.wind);

  static String _normalizeDigits(String input) {
    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    const persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    var out = input.replaceAll('،', ',');
    for (int i = 0; i < 10; i++) {
      out = out
          .replaceAll(arabicDigits[i], '$i')
          .replaceAll(persianDigits[i], '$i');
    }
    return out;
  }

  static Color? _parseSingleColor(String raw) {
    final token = raw.trim().toLowerCase();
    if (token.isEmpty) return null;

    const namedColors = <String, Color>{
      'gold': Color(0xFFFFD700),
      'yellow': Color(0xFFFFEA00),
      'amber': Color(0xFFFFB300),
      'red': Color(0xFFFF1744),
      'blue': Color(0xFF0057FF),
      'sky': Color(0xFF38BDF8),
      'green': Color(0xFF00E676),
      'white': Color(0xFFFFFFFF),
      'black': Color(0xFF000000),
      'grey': Color(0xFF64748B),
      'gray': Color(0xFF64748B),
      'brown': Color(0xFF78350F),
      'navy': Color(0xFF1E3A8A),
      'indigo': Color(0xFF6366F1),
      'lime': Color(0xFF84CC16),
      'magenta': Color(0xFFD946EF),
      'pink': Color(0xFFFF4081),
      'purple': Color(0xFFAA00FF),
      'cyan': Color(0xFF00E5FF),
      'orange': Color(0xFFFF6D00),
      'silver': Color(0xFFE2E8F0),
      'teal': Color(0xFF1DE9B6),
    };
    if (namedColors.containsKey(token)) {
      return namedColors[token];
    }

    var hex = token.startsWith('#') ? token.substring(1) : token;
    if (hex.startsWith('0x')) hex = hex.substring(2);
    if (hex.length == 3) {
      hex = '${hex[0]}${hex[0]}${hex[1]}${hex[1]}${hex[2]}${hex[2]}';
    }
    if (hex.length == 6) {
      hex = 'FF$hex';
    }
    if (hex.length == 8) {
      final parsed = int.tryParse(hex, radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return null;
  }

  static List<Color>? _parseColorList(String raw) {
    final parts = raw.split(RegExp(r'[\s,+]+'));
    final colors = <Color>[];
    for (final part in parts) {
      final c = _parseSingleColor(part);
      if (c != null) colors.add(c);
    }
    return colors.isEmpty ? null : colors;
  }

  static _ParsedEffects _parseEffects(String rawDesc) {
    final trimmed = rawDesc.trim();
    if (trimmed.isEmpty) return const _ParsedEffects();

    final normalized = _normalizeDigits(trimmed);

    int? particleCount;
    double particleScale = 1.0;
    OccasionTopBarStyle topBarStyle = OccasionTopBarStyle.auto;
    List<Color>? lightColors;
    double lightPower = 1.0;
    double glowStrength = 0.0;
    Color? glowColor;
    bool? showBalloons;
    bool? showRibbons;
    bool? enableRain;
    bool? enableSun;
    bool? enableWind;
    double windPower = 1.0;

    final kvRegex = RegExp(
      r'([a-zA-Z_]+)\s*[:=]\s*(.+?)(?=\s+[a-zA-Z_]+\s*[:=]|\s*[\|\n;]|$)',
    );
    final matches = kvRegex.allMatches(normalized).toList();

    for (final m in matches) {
      final key = (m.group(1) ?? '').trim().toLowerCase();
      final val = (m.group(2) ?? '').trim();
      final valLower = val.toLowerCase();

      switch (key) {
        case 'top':
        case 'garland':
        case 'bar':
        case 'header':
          if (valLower == 'off' ||
              valLower == 'none' ||
              valLower == 'false' ||
              valLower == '0' ||
              valLower == 'no') {
            topBarStyle = OccasionTopBarStyle.off;
          } else if (valLower == 'ramadan' ||
              valLower == 'lantern' ||
              valLower == 'lanterns') {
            topBarStyle = OccasionTopBarStyle.ramadan;
          } else if (valLower == 'stars' ||
              valLower == 'star' ||
              valLower == 'curtain' ||
              valLower == 'crystal' ||
              valLower == 'chandeliers' ||
              valLower == '3') {
            topBarStyle = OccasionTopBarStyle.stars;
          } else if (valLower == 'lights' ||
              valLower == 'light' ||
              valLower == 'string' ||
              valLower == 'on' ||
              valLower == 'true' ||
              valLower == '1') {
            topBarStyle = OccasionTopBarStyle.lights;
          } else if (valLower == 'auto') {
            topBarStyle = OccasionTopBarStyle.auto;
          }
          break;

        case 'colors':
        case 'color':
        case 'lights':
        case 'light_color':
        case 'light_colors':
          lightColors = _parseColorList(val);
          break;

        case 'power':
        case 'light_power':
        case 'intensity':
        case 'strength':
          final parsed = double.tryParse(valLower);
          if (parsed != null) {
            lightPower = parsed.clamp(0.2, 2.5);
          }
          break;

        case 'count':
        case 'density':
          final parsed = int.tryParse(valLower);
          if (parsed != null) {
            particleCount = parsed;
          }
          break;

        case 'size':
        case 'scale':
          final cleanVal = valLower.replaceAll('px', '').trim();
          final parsed = double.tryParse(cleanVal);
          if (parsed != null && parsed > 0) {
            particleScale = (parsed >= 6.0 ? parsed / 25.0 : parsed)
                .clamp(0.35, 3.0);
          }
          break;

        case 'glow':
        case 'blink':
        case 'flash':
        case 'twinkle':
          if (valLower == 'on' || valLower == 'true' || valLower == 'yes') {
            glowStrength = 1.0;
          } else if (valLower == 'off' ||
              valLower == 'false' ||
              valLower == 'no' ||
              valLower == 'none' ||
              valLower == '0') {
            glowStrength = 0.0;
          } else {
            final parsed = double.tryParse(valLower);
            if (parsed != null) {
              glowStrength = parsed.clamp(0.0, 2.0);
            }
          }
          break;

        case 'glow_color':
        case 'glowcolor':
          glowColor = _parseSingleColor(val);
          break;

        case 'balloons':
        case 'balloon':
        case 'baloons':
        case 'baloon':
          if (valLower == 'on' ||
              valLower == 'true' ||
              valLower == '1' ||
              valLower == 'yes') {
            showBalloons = true;
          } else if (valLower == 'off' ||
              valLower == 'false' ||
              valLower == '0' ||
              valLower == 'no' ||
              valLower == 'none') {
            showBalloons = false;
          }
          break;

        case 'ribbons':
        case 'ribbon':
        case 'confetti':
          if (valLower == 'on' ||
              valLower == 'true' ||
              valLower == '1' ||
              valLower == 'yes') {
            showRibbons = true;
          } else if (valLower == 'off' ||
              valLower == 'false' ||
              valLower == '0' ||
              valLower == 'no' ||
              valLower == 'none') {
            showRibbons = false;
          }
          break;

        case 'weather':
        case 'mode':
          final tokens = valLower.split(RegExp(r'[\s,+|]+'));
          for (final t in tokens) {
            if (t == 'rain' || t == 'rainy' || t == 'مطر') {
              enableRain = true;
            } else if (t == 'sun' ||
                t == 'sunny' ||
                t == 'summer' ||
                t == 'شمس' ||
                t == 'مشمس') {
              enableSun = true;
            } else if (t == 'wind' ||
                t == 'windy' ||
                t == 'storm' ||
                t == 'رياح') {
              enableWind = true;
            } else if (t == 'off' || t == 'none') {
              enableRain = false;
              enableSun = false;
              enableWind = false;
            }
          }
          break;

        case 'rain':
          if (valLower == 'on' || valLower == 'true' || valLower == '1') {
            enableRain = true;
          } else if (valLower == 'off' ||
              valLower == 'false' ||
              valLower == '0') {
            enableRain = false;
          }
          break;

        case 'sun':
        case 'sunny':
          if (valLower == 'on' || valLower == 'true' || valLower == '1') {
            enableSun = true;
          } else if (valLower == 'off' ||
              valLower == 'false' ||
              valLower == '0') {
            enableSun = false;
          }
          break;

        case 'wind':
        case 'shake':
          if (valLower == 'on' || valLower == 'true' || valLower == '1') {
            enableWind = true;
          } else if (valLower == 'off' ||
              valLower == 'false' ||
              valLower == '0') {
            enableWind = false;
          } else {
            final parsed = double.tryParse(valLower);
            if (parsed != null && parsed > 0) {
              enableWind = true;
              windPower = parsed.clamp(0.4, 2.0);
            }
          }
          break;
      }
    }

    // Backwards compatibility: if admin sent only a bare number (e.g. "15") without key=value options
    if (particleCount == null && matches.isEmpty) {
      final bareMatch = RegExp(r'\d+').firstMatch(normalized);
      if (bareMatch != null) {
        particleCount = int.tryParse(bareMatch.group(0)!);
      }
    }

    return _ParsedEffects(
      particleCount: particleCount,
      particleScale: particleScale,
      topBarStyle: topBarStyle,
      lightColors: lightColors,
      lightPower: lightPower,
      glowStrength: glowStrength,
      glowColor: glowColor,
      showBalloons: showBalloons,
      showRibbons: showRibbons,
      enableRain: enableRain,
      enableSun: enableSun,
      enableWind: enableWind,
      windPower: windPower,
      hasExplicitOptions: matches.isNotEmpty,
    );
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
    } else if (normalized.contains('rain') ||
        normalized.contains('مطر') ||
        normalized.contains('امطار')) {
      detected = OccasionType.rain;
    } else if (normalized.contains('sun') ||
        normalized.contains('sunny') ||
        normalized.contains('summer') ||
        normalized.contains('شمس') ||
        normalized.contains('مشمس') ||
        normalized.contains('صيف')) {
      detected = OccasionType.sun;
    } else if (normalized.contains('wind') ||
        normalized.contains('storm') ||
        normalized.contains('breeze') ||
        normalized.contains('رياح') ||
        normalized.contains('عاصفه') ||
        normalized.contains('هواء')) {
      detected = OccasionType.wind;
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

    final effects = _parseEffects(desc);

    if (detected == OccasionType.none && effects.hasExplicitOptions) {
      if (effects.enableRain == true) {
        detected = OccasionType.rain;
      } else if (effects.enableSun == true) {
        detected = OccasionType.sun;
      } else if (effects.enableWind == true) {
        detected = OccasionType.wind;
      } else {
        detected = OccasionType.celebration;
      }
    }

    return OccasionConfig(
      type: detected,
      rawTitle: title.trim(),
      desc: desc.trim(),
      imageUrl: cleanImage,
      particleCount: effects.particleCount,
      particleScale: effects.particleScale,
      topBarStyle: effects.topBarStyle,
      lightColors: effects.lightColors,
      lightPower: effects.lightPower,
      glowStrength: effects.glowStrength,
      glowColor: effects.glowColor,
      showBalloons: effects.showBalloons,
      showRibbons: effects.showRibbons,
      enableRain: effects.enableRain,
      enableSun: effects.enableSun,
      enableWind: effects.enableWind,
      windPower: effects.windPower,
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
  final bool useCustomImage;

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
    this.useCustomImage = false,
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
  final ValueNotifier<double> _elapsedNotifier = ValueNotifier<double>(0.0);
  late List<_AmbientParticle> _particles;

  ui.Image? _customUiImage;
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;
  String _loadedImageUrl = '';

  @override
  void initState() {
    super.initState();
    _particles = _generateParticles(widget.occasion);
    _resolveCustomImageIfNeeded(widget.occasion.imageUrl);
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant SeasonalAtmosphereOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    final imgChanged = oldWidget.occasion.imageUrl != widget.occasion.imageUrl;
    final particlesChanged =
        oldWidget.occasion.type != widget.occasion.type ||
        imgChanged ||
        oldWidget.occasion.particleCount != widget.occasion.particleCount ||
        oldWidget.occasion.particleScale != widget.occasion.particleScale ||
        oldWidget.occasion.showBalloons != widget.occasion.showBalloons ||
        oldWidget.occasion.showRibbons != widget.occasion.showRibbons ||
        oldWidget.occasion.enableRain != widget.occasion.enableRain ||
        oldWidget.occasion.enableSun != widget.occasion.enableSun ||
        oldWidget.occasion.enableWind != widget.occasion.enableWind ||
        oldWidget.occasion.windPower != widget.occasion.windPower ||
        !_colorsEqual(oldWidget.occasion.lightColors, widget.occasion.lightColors);

    if (particlesChanged) {
      _particles = _generateParticles(widget.occasion);
    }
    if (imgChanged) {
      _resolveCustomImageIfNeeded(widget.occasion.imageUrl);
    }
    _syncTicker();
  }

  bool _colorsEqual(List<Color>? a, List<Color>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].value != b[i].value) return false;
    }
    return true;
  }

  void _syncTicker() {
    if (widget.occasion.isActive) {
      _ticker ??= createTicker((elapsed) {
        if (!mounted) return;
        _elapsedNotifier.value = elapsed.inMicroseconds / 1000000.0;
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
    _elapsedNotifier.dispose();
    super.dispose();
  }

  List<_AmbientParticle> _generateParticles(OccasionConfig occasion) {
    final type = occasion.type;
    final hasCustomImage = occasion.hasCustomImage;
    final customCount = occasion.particleCount;
    final sizeScale = occasion.particleScale;
    final rng = math.Random(107 + type.index * 31);
    final includeBalloons =
        occasion.showBalloons ??
        (type == OccasionType.eid || type == OccasionType.celebration);
    final includeRibbons = occasion.showRibbons;

    final fallbackBalloonPalette =
        occasion.lightColors ??
        const [
          Color(0xFFFF1744),
          Color(0xFF0057FF),
          Color(0xFF00E676),
          Color(0xFFFFD700),
          Color(0xFFFF4081),
        ];

    // Light, airy, tasteful particle density when rendering a custom PNG
    if (hasCustomImage) {
      final count = (customCount ?? 10).clamp(0, 40);
      if (count == 0 && !includeBalloons && includeRibbons != true) {
        return const [];
      }

      final pngGlowPalette =
          occasion.lightColors ?? const [Color(0xFFFEF08A), Color(0xFFFFFFFF)];

      final list = List.generate(count, (i) {
        final depth = rng.nextDouble(); // 0 = far/small, 1 = close/larger
        return _AmbientParticle(
          x: (i + 0.2 + rng.nextDouble() * 0.6) / math.max(1, count),
          initialProgress: rng.nextDouble(),
          speed: 0.048 + depth * 0.052, // gentle peaceful continuous fall
          size: (18.0 + depth * 14.0) * sizeScale, // 18px..32px * sizeScale
          swayAmp: 10.0 + rng.nextDouble() * 14.0,
          swayFreq: 0.65 + rng.nextDouble() * 0.8,
          phase: rng.nextDouble() * math.pi * 2,
          rotationSpeed: (rng.nextDouble() - 0.5) * 0.8,
          opacity: 0.55 + depth * 0.35,
          color: pngGlowPalette[i % pngGlowPalette.length],
          shape: 0,
          useCustomImage: true,
        );
      });

      if (includeBalloons) {
        final balloonTotal = count == 0 ? 4 : math.max(3, (count * 0.35).round());
        for (int b = 0; b < balloonTotal; b++) {
          final depth = rng.nextDouble();
          list.add(
            _AmbientParticle(
              x: (b + 0.15 + rng.nextDouble() * 0.7) / balloonTotal,
              initialProgress: rng.nextDouble(),
              speed: 0.052 + depth * 0.045,
              size: (17.0 + depth * 9.0) * sizeScale,
              swayAmp: 10.0 + rng.nextDouble() * 16.0,
              swayFreq: 0.7 + rng.nextDouble() * 0.8,
              phase: rng.nextDouble() * math.pi * 2,
              rotationSpeed: 0.0,
              opacity: 0.72 + depth * 0.25,
              color: fallbackBalloonPalette[b % fallbackBalloonPalette.length],
              shape: 3,
            ),
          );
        }
      }

      if (includeRibbons == true) {
        final ribbonTotal = math.max(6, (count * 0.6).round());
        for (int r = 0; r < ribbonTotal; r++) {
          final depth = rng.nextDouble();
          list.add(
            _AmbientParticle(
              x: (r + 0.15 + rng.nextDouble() * 0.7) / ribbonTotal,
              initialProgress: rng.nextDouble(),
              speed: 0.058 + depth * 0.068,
              size: (5.5 + depth * 5.5) * sizeScale,
              swayAmp: 10.0 + rng.nextDouble() * 18.0,
              swayFreq: 0.8 + rng.nextDouble() * 1.1,
              phase: rng.nextDouble() * math.pi * 2,
              rotationSpeed: (rng.nextDouble() - 0.5) * 2.4,
              opacity: 0.55 + depth * 0.35,
              color: fallbackBalloonPalette[r % fallbackBalloonPalette.length],
              shape: r % 3 == 0 ? 2 : 0,
            ),
          );
        }
      }

      return list;
    }

    final List<Color> palette;
    int count;

    switch (type) {
      case OccasionType.winter:
        palette = occasion.lightColors ??
            const [
              Color(0xFFFFFFFF),
              Color(0xFFF0F9FF),
              Color(0xFFE0F2FE),
            ];
        count = 22;
        break;
      case OccasionType.rain:
        palette = occasion.lightColors ??
            const [
              Color(0xFFE0F2FE),
              Color(0xFFBAE6FD),
              Color(0xFF7DD3FC),
              Color(0xFFFFFFFF),
            ];
        count = 36;
        break;
      case OccasionType.sun:
        palette = occasion.lightColors ??
            const [
              Color(0xFFFFFBEB),
              Color(0xFFFDE68A),
              Color(0xFFFBBF24),
              Color(0xFFFFFFFF),
            ];
        count = 18;
        break;
      case OccasionType.wind:
        palette = occasion.lightColors ??
            const [
              Color(0xFFCBD5E1),
              Color(0xFF93C5FD),
              Color(0xFF34D399),
              Color(0xFFFDE68A),
            ];
        count = 18;
        break;
      case OccasionType.newYear:
        palette = occasion.lightColors ??
            const [
              Color(0xFFFFD700),
              Color(0xFF0057FF),
              Color(0xFFFF1744),
              Color(0xFF00E676),
              Color(0xFFAA00FF),
              Color(0xFFFFFFFF),
            ];
        count = 18;
        break;
      case OccasionType.ramadan:
        palette = occasion.lightColors ??
            const [
              Color(0xFFFDE68A),
              Color(0xFFFBBF24),
              Color(0xFFF59E0B),
              Color(0xFFFFFFFF),
            ];
        count = 15;
        break;
      case OccasionType.eid:
        palette = occasion.lightColors ??
            const [
              Color(0xFFFFD700),
              Color(0xFF00E676),
              Color(0xFF0057FF),
              Color(0xFFFF4081),
              Color(0xFFFF1744),
            ];
        count = 16;
        break;
      case OccasionType.celebration:
      case OccasionType.customPng:
      case OccasionType.none:
        palette = occasion.lightColors ??
            const [
              Color(0xFFFFD700),
              Color(0xFF0057FF),
              Color(0xFF00E676),
              Color(0xFFFF1744),
            ];
        count = 16;
        break;
    }

    final finalCount = (customCount ?? count).clamp(0, 60);
    final list = <_AmbientParticle>[];

    if (finalCount > 0) {
      for (int i = 0; i < finalCount; i++) {
        final depth = rng.nextDouble();
        int shape = 0;
        if (type == OccasionType.rain) {
          shape = 4; // raindrop
        } else if (type == OccasionType.sun) {
          shape = 5; // sunlit floating mote
        } else if (type == OccasionType.wind) {
          shape = 6; // wind-blown leaf/streak
        } else if (type == OccasionType.winter &&
            !includeBalloons &&
            includeRibbons != true) {
          shape = 1;
        } else if (type == OccasionType.ramadan &&
            !includeBalloons &&
            includeRibbons != true) {
          shape = i % 2 == 0 ? 2 : 1;
        } else if (includeRibbons == false) {
          shape = includeBalloons ? 3 : 2;
        } else if (includeBalloons) {
          shape = i % 3 == 0 ? 3 : (i % 2 == 0 ? 0 : 2);
        } else {
          shape = i % 3 == 0 ? 2 : 0;
        }

        final double baseSize;
        final double speed;
        if (shape == 4) {
          baseSize = 13.0 + depth * 12.0;
          speed = 0.48 + depth * 0.42;
        } else if (shape == 5) {
          baseSize = 3.5 + depth * 5.0;
          speed = 0.025 + depth * 0.032;
        } else if (shape == 6) {
          baseSize = 6.0 + depth * 6.5;
          speed = 0.24 + depth * 0.26;
        } else if (shape == 3) {
          baseSize = 17.0 + depth * 9.0;
          speed = 0.058 + depth * 0.072;
        } else if (type == OccasionType.winter) {
          baseSize = 2.6 + depth * 4.4;
          speed = 0.042 + depth * 0.052;
        } else {
          baseSize = 5.5 + depth * 5.5;
          speed = 0.058 + depth * 0.072;
        }

        list.add(
          _AmbientParticle(
            x: (i + 0.15 + rng.nextDouble() * 0.7) / finalCount,
            initialProgress: rng.nextDouble(),
            speed: speed,
            size: baseSize * sizeScale,
            swayAmp: shape == 4 ? 2.0 : (10.0 + rng.nextDouble() * 20.0),
            swayFreq: 0.8 + rng.nextDouble() * 1.1,
            phase: rng.nextDouble() * math.pi * 2,
            rotationSpeed: (rng.nextDouble() - 0.5) * 2.4,
            opacity: shape == 3
                ? (0.72 + depth * 0.25)
                : (shape == 4
                    ? (0.45 + depth * 0.35)
                    : (0.5 + depth * 0.42)),
            color: palette[i % palette.length],
            shape: shape,
          ),
        );
      }
    }

    if (occasion.hasRain && type != OccasionType.rain) {
      for (int r = 0; r < 24; r++) {
        final depth = rng.nextDouble();
        list.add(
          _AmbientParticle(
            x: rng.nextDouble(),
            initialProgress: rng.nextDouble(),
            speed: 0.48 + depth * 0.40,
            size: (13.0 + depth * 11.0) * sizeScale,
            swayAmp: 2.0,
            swayFreq: 1.0,
            phase: rng.nextDouble() * math.pi * 2,
            rotationSpeed: 0.0,
            opacity: 0.45 + depth * 0.32,
            color: const Color(0xFFBAE6FD),
            shape: 4,
          ),
        );
      }
    }

    if (occasion.hasWind && type != OccasionType.wind) {
      for (int w = 0; w < 10; w++) {
        final depth = rng.nextDouble();
        list.add(
          _AmbientParticle(
            x: rng.nextDouble(),
            initialProgress: rng.nextDouble(),
            speed: 0.24 + depth * 0.25,
            size: (6.0 + depth * 6.0) * sizeScale,
            swayAmp: 14.0 + rng.nextDouble() * 16.0,
            swayFreq: 1.2 + rng.nextDouble(),
            phase: rng.nextDouble() * math.pi * 2,
            rotationSpeed: (rng.nextDouble() - 0.5) * 3.0,
            opacity: 0.5 + depth * 0.35,
            color: const Color(0xFF86EFAC),
            shape: 6,
          ),
        );
      }
    }

    return list;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.occasion.isActive) return const SizedBox.shrink();

    return RepaintBoundary(
      child: IgnorePointer(
        ignoring: true,
        child: CustomPaint(
          size: Size.infinite,
          painter: _AmbientSeasonalPainter(
            occasion: widget.occasion,
            particles: _particles,
            elapsedNotifier: _elapsedNotifier,
            topSafePadding: MediaQuery.of(context).padding.top,
            customImage: _customUiImage,
          ),
        ),
      ),
    );
  }
}

class _AmbientSeasonalPainter extends CustomPainter {
  final OccasionConfig occasion;
  final List<_AmbientParticle> particles;
  final ValueNotifier<double> elapsedNotifier;
  final double topSafePadding;
  final ui.Image? customImage;

  _AmbientSeasonalPainter({
    required this.occasion,
    required this.particles,
    required this.elapsedNotifier,
    required this.topSafePadding,
    required this.customImage,
  }) : super(repaint: elapsedNotifier);

  double get elapsedSeconds => elapsedNotifier.value;
  OccasionType get type => occasion.type;

  @override
  void paint(Canvas canvas, Size size) {
    // 0A. Sunny Bright Atmosphere (when `sun` / `weather=sun` is active)
    if (occasion.hasSun) {
      _drawSunnyAtmosphere(canvas, size);
    }

    // 0B. Visible Flowing Wind Streaks (when `wind` / `weather=wind` is active)
    if (occasion.hasWind) {
      _drawWindAtmosphere(canvas, size);
    }

    // 0C. Full-Screen Ambient Pulsing Glow (when `glow=on` or `glow > 0`)
    if (occasion.glowStrength > 0.0) {
      _drawScreenGlow(canvas, size);
    }

    // 1. Top-Edge Seasonal Header Garland / Lanterns / Starlight Curtain (`top=`)
    final effectiveTopBar = switch (occasion.topBarStyle) {
      OccasionTopBarStyle.off => OccasionTopBarStyle.off,
      OccasionTopBarStyle.lights => OccasionTopBarStyle.lights,
      OccasionTopBarStyle.ramadan => OccasionTopBarStyle.ramadan,
      OccasionTopBarStyle.stars => OccasionTopBarStyle.stars,
      OccasionTopBarStyle.auto => type == OccasionType.ramadan
          ? OccasionTopBarStyle.ramadan
          : (type == OccasionType.newYear || type == OccasionType.eid)
              ? OccasionTopBarStyle.lights
              : OccasionTopBarStyle.off,
    };

    if (effectiveTopBar == OccasionTopBarStyle.ramadan) {
      _drawRamadanLanterns(canvas, size);
    } else if (effectiveTopBar == OccasionTopBarStyle.lights) {
      _drawFestiveStringLights(canvas, size);
    } else if (effectiveTopBar == OccasionTopBarStyle.stars) {
      _drawStarlightCurtain(canvas, size);
    }

    // 2. Continuous Seamless Particles (Balloons, Custom PNGs, Weather, Native Shapes)
    for (final p in particles) {
      final cycle = (p.initialProgress + elapsedSeconds * p.speed) % 1.0;

      // Soft vertical/horizontal fade near screen edges for seamless entry/exit
      double edgeFade = 1.0;
      if (cycle < 0.08) {
        edgeFade = cycle / 0.08;
      } else if (cycle > 0.88) {
        edgeFade = (1.0 - cycle) / 0.12;
      }
      final alpha = (p.opacity * edgeFade).clamp(0.0, 1.0);
      if (alpha <= 0.01) continue;

      final bool isBalloon = p.shape == 3;
      final bool isWindParticle = p.shape == 6;

      double px;
      double py;
      if (isWindParticle) {
        px = -40 + cycle * (size.width + 80);
        py =
            (p.x * size.height * 0.85) +
            size.height * 0.06 +
            math.sin(elapsedSeconds * p.swayFreq + p.phase) * p.swayAmp;
      } else {
        final double windDriftX = occasion.hasWind
            ? (cycle * 75.0 * occasion.windPower +
                  math.sin(elapsedSeconds * 3.8 + p.phase) *
                      12.0 *
                      occasion.windPower)
            : 0.0;
        final double rainTiltX = p.shape == 4 ? (cycle * 55.0) : 0.0;
        px =
            (p.x * size.width +
                math.sin(elapsedSeconds * p.swayFreq + p.phase) * p.swayAmp +
                windDriftX +
                rainTiltX) %
            (size.width + 40);
        py = isBalloon
            ? (size.height + 42 - cycle * (size.height + 84))
            : (-44 + cycle * (size.height + 88));
      }

      canvas.save();
      canvas.translate(px, py);

      final glowStrength = occasion.glowStrength;

      if (isBalloon) {
        if (glowStrength > 0.0) {
          final bGlowWave = math
              .pow(
                0.5 + 0.5 * math.sin(elapsedSeconds * 3.0 + p.phase * 1.9),
                1.6,
              )
              .toDouble();
          final haloOpacity =
              (alpha * (0.10 + 0.28 * bGlowWave) * glowStrength).clamp(0.0, 0.65);
          canvas.drawCircle(
            Offset.zero,
            p.size * (1.28 + 0.18 * bGlowWave),
            Paint()..color = p.color.withOpacity(haloOpacity * 0.45),
          );
          canvas.drawCircle(
            Offset.zero,
            p.size * 0.98,
            Paint()..color = p.color.withOpacity(haloOpacity),
          );
        }
        _drawBalloon(canvas, p.size, p.color, alpha);
      } else if (p.useCustomImage && customImage != null) {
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

        double glowWave = 0.0;
        final activeGlowColor = occasion.glowColor ?? p.color;
        if (glowStrength > 0.0) {
          glowWave = math
              .pow(
                0.5 + 0.5 * math.sin(elapsedSeconds * 3.4 + p.phase * 2.1),
                1.6,
              )
              .toDouble();

          final maxDim = math.max(drawW, drawH);
          // Zero-blur multi-ring radial bloom (fast even on low-end Android GPUs)
          final haloOpacity =
              (alpha * (0.14 + 0.44 * glowWave) * glowStrength).clamp(0.0, 0.78);
          canvas.drawCircle(
            Offset.zero,
            maxDim * (0.78 + 0.24 * glowWave),
            Paint()..color = activeGlowColor.withOpacity(haloOpacity * 0.32),
          );
          canvas.drawCircle(
            Offset.zero,
            maxDim * (0.56 + 0.18 * glowWave),
            Paint()..color = activeGlowColor.withOpacity(haloOpacity * 0.65),
          );
          canvas.drawCircle(
            Offset.zero,
            maxDim * 0.38,
            Paint()
              ..color = Colors.white.withOpacity(
                (alpha * 0.36 * glowWave * glowStrength).clamp(0.0, 0.75),
              ),
          );
        }

        final imgAlpha = glowStrength > 0.0
            ? (alpha * (0.78 + 0.22 * glowWave)).clamp(0.0, 1.0)
            : alpha;
        final paint = Paint()
          ..color = Color.fromRGBO(255, 255, 255, imgAlpha)
          ..filterQuality = FilterQuality.low;
        canvas.drawImageRect(customImage!, src, dst, paint);

        // Luminous flash + dual twinkling starlight sparkles over the PNG image
        if (glowStrength > 0.0 && glowWave > 0.12) {
          final maxDim = math.max(drawW, drawH);
          final flashOpacity =
              (alpha * 0.46 * glowWave * glowStrength).clamp(0.0, 0.85);
          canvas.drawCircle(
            Offset.zero,
            maxDim * 0.36 * glowWave,
            Paint()
              ..color = activeGlowColor.withOpacity(flashOpacity)
              ..blendMode = BlendMode.plus,
          );

          if (glowWave > 0.28) {
            final glintAlpha =
                (alpha * ((glowWave - 0.28) / 0.72)).clamp(0.0, 1.0);
            final glintPaint = Paint()
              ..color = Colors.white.withOpacity(glintAlpha);
            canvas.save();
            canvas.translate(drawW * 0.24, -drawH * 0.24);
            _drawFourPointStar(
              canvas,
              (maxDim * 0.22 * glowWave * glowStrength.clamp(0.7, 1.6))
                  .clamp(3.0, 13.0),
              glintPaint,
            );
            canvas.restore();

            canvas.save();
            canvas.translate(-drawW * 0.22, drawH * 0.20);
            _drawFourPointStar(
              canvas,
              (maxDim * 0.13 * glowWave * glowStrength.clamp(0.7, 1.5))
                  .clamp(2.0, 8.0),
              Paint()..color = activeGlowColor.withOpacity(glintAlpha),
            );
            canvas.restore();
          }
        }
      } else {
        double glowWave = 0.0;
        if (glowStrength > 0.0) {
          glowWave = math
              .pow(
                0.5 + 0.5 * math.sin(elapsedSeconds * 3.5 + p.phase * 2.0),
                1.5,
              )
              .toDouble();
          final auraColor = occasion.glowColor ?? p.color;
          final auraOpacity =
              (alpha * (0.14 + 0.38 * glowWave) * glowStrength).clamp(0.0, 0.72);
          canvas.drawCircle(
            Offset.zero,
            p.size * (1.55 + 0.45 * glowWave),
            Paint()..color = auraColor.withOpacity(auraOpacity * 0.38),
          );
          canvas.drawCircle(
            Offset.zero,
            p.size * (1.0 + 0.25 * glowWave),
            Paint()..color = auraColor.withOpacity(auraOpacity),
          );
        }

        final nativeGlowFactor = glowStrength > 0.0
            ? (0.52 + 0.48 * glowWave).clamp(0.25, 1.0)
            : 1.0;
        final effectiveAlpha = (alpha * nativeGlowFactor).clamp(0.0, 1.0);

        final paint = Paint()
          ..color = p.color.withOpacity(effectiveAlpha)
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
            _drawSnowFlurry(canvas, p.size, p.color, effectiveAlpha);
          } else {
            final glow = Paint()
              ..color = p.color.withOpacity(effectiveAlpha * 0.35);
            canvas.drawCircle(Offset.zero, p.size * 0.9, glow);
            canvas.drawCircle(Offset.zero, p.size * 0.42, paint);
          }
        } else if (p.shape == 2) {
          final twinkle =
              (0.55 + 0.45 * math.sin(elapsedSeconds * 4.5 + p.phase))
                  .clamp(0.25, 1.0);
          paint.color =
              p.color.withOpacity((effectiveAlpha * twinkle).clamp(0.0, 1.0));
          canvas.rotate(elapsedSeconds * p.rotationSpeed * 0.35);
          _drawFourPointStar(canvas, p.size * 0.95, paint);
          if (glowStrength > 0.0 && glowWave > 0.45) {
            canvas.drawCircle(
              Offset.zero,
              p.size * 0.28,
              Paint()..color = Colors.white.withOpacity(effectiveAlpha * 0.85),
            );
          }
        } else if (p.shape == 4) {
          _drawRaindrop(
            canvas,
            p.size,
            p.color,
            effectiveAlpha,
            cycle,
            occasion.hasWind,
          );
        } else if (p.shape == 5) {
          _drawSunMote(canvas, p.size, p.color, effectiveAlpha, p.phase);
        } else if (p.shape == 6) {
          canvas.rotate(elapsedSeconds * p.rotationSpeed + p.phase);
          _drawWindLeaf(canvas, p.size, p.color, effectiveAlpha);
        }
      }

      canvas.restore();
    }
  }

  void _drawScreenGlow(Canvas canvas, Size size) {
    final strength = occasion.glowStrength.clamp(0.0, 2.0);
    final power = occasion.lightPower.clamp(0.4, 2.2);
    final palette =
        occasion.lightColors ??
        (occasion.glowColor != null
            ? [occasion.glowColor!]
            : const [
                Color(0xFF0057FF),
                Color(0xFFFF1744),
                Color(0xFF00E676),
                Color(0xFFFFD700),
              ]);

    final beacons = [
      (Offset(size.width * 0.15, topSafePadding + 40), size.width * 0.62, 0.0),
      (Offset(size.width * 0.85, topSafePadding + 45), size.width * 0.62, 1.7),
      (Offset(size.width * 0.50, topSafePadding + 10), size.width * 0.72, 3.2),
      (Offset(0.0, size.height * 0.45), size.width * 0.52, 2.4),
      (Offset(size.width, size.height * 0.58), size.width * 0.52, 4.1),
      (Offset(size.width * 0.50, size.height * 0.95), size.width * 0.68, 0.9),
    ];

    for (int i = 0; i < beacons.length; i++) {
      final (center, radius, phaseOffset) = beacons[i];
      final color = palette[i % palette.length];
      final wave = math
          .pow(
            0.5 + 0.5 * math.sin(elapsedSeconds * 2.1 + phaseOffset),
            1.4,
          )
          .toDouble();
      final peakOpacity =
          ((0.06 + 0.19 * wave) * strength * (0.75 + 0.25 * power))
              .clamp(0.02, 0.42);

      final paint = Paint()
        ..shader = ui.Gradient.radial(
          center,
          radius,
          [
            color.withOpacity(peakOpacity),
            color.withOpacity(peakOpacity * 0.35),
            color.withOpacity(0.0),
          ],
          const [0.0, 0.45, 1.0],
        );
      canvas.drawCircle(center, radius, paint);
    }
  }

  void _drawRamadanLanterns(Canvas canvas, Size size) {
    final swayBoost = occasion.hasWind ? (2.5 * occasion.windPower) : 1.0;
    final sway = math.sin(elapsedSeconds * (occasion.hasWind ? 2.6 : 1.4)) *
        0.055 *
        swayBoost;
    final yStart = topSafePadding;
    final power = occasion.lightPower;
    final accentColor =
        (occasion.lightColors != null && occasion.lightColors!.isNotEmpty)
            ? occasion.lightColors!.first
            : const Color(0xFFFBBF24);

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

      final pulse =
          ((0.2 + 0.08 * math.sin(elapsedSeconds * 2.8 + s.x)) * power)
              .clamp(0.05, 0.85);
      final glowPaint = Paint()
        ..color = accentColor.withOpacity(pulse)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          (9 * (0.7 + 0.3 * power)).clamp(3.0, 20.0),
        );
      canvas.drawCircle(
        Offset(0, s.len + 12 * s.scale),
        15 * s.scale * (0.85 + 0.15 * power),
        glowPaint,
      );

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
    final power = occasion.lightPower;
    final wirePaint = Paint()
      ..color = Colors.white.withOpacity(0.45)
      ..strokeWidth = 1.35
      ..style = PaintingStyle.stroke;

    const bulbCount = 9;
    final path = Path()..moveTo(0, yBase);
    for (int i = 0; i < bulbCount; i++) {
      final x1 = (i + 0.5) * (size.width / bulbCount);
      final x2 = (i + 1.0) * (size.width / bulbCount);
      path.quadraticBezierTo(x1, yBase + 15, x2, yBase + 2);
    }
    canvas.drawPath(path, wirePaint);

    final bulbColors =
        occasion.lightColors ??
        (type == OccasionType.eid
            ? const [
                Color(0xFFFFD700),
                Color(0xFF00E676),
                Color(0xFF0057FF),
                Color(0xFFFF1744),
              ]
            : const [
                Color(0xFFFFD700),
                Color(0xFFFF1744),
                Color(0xFF00E676),
                Color(0xFF0057FF),
                Color(0xFFFFFFFF),
              ]);

    final socketPaint = Paint()..color = const Color(0xFF1E293B).withOpacity(0.75);

    for (int i = 0; i < bulbCount; i++) {
      final bx = (i + 0.5) * (size.width / bulbCount);
      final by = yBase + 12.5;
      final twinkle =
          (0.45 + 0.55 * math.sin(elapsedSeconds * 3.4 + i * 1.15))
              .clamp(0.25, 1.0);
      final c = bulbColors[i % bulbColors.length];

      // Bulb cap socket
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(bx, by - 4.5), width: 4.4, height: 3.4),
          const Radius.circular(1.0),
        ),
        socketPaint,
      );

      final outerGlowOpacity = (0.48 * power * twinkle).clamp(0.08, 0.95);
      final blurSigma = (7.5 * (0.75 + 0.45 * power)).clamp(3.0, 18.0);
      final outerGlowRadius = (9.5 * (0.78 + 0.32 * power)).clamp(5.0, 20.0);
      final bulbRadius = (3.8 * (0.9 + 0.14 * power)).clamp(2.8, 6.2);

      // Wide colored halo (for black/very dark bulbs, add soft silver rim so it glows)
      final haloColor = c.computeLuminance() < 0.06
          ? const Color(0xFF94A3B8)
          : c;
      final glow = Paint()
        ..color = haloColor.withOpacity(outerGlowOpacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma);
      canvas.drawCircle(Offset(bx, by), outerGlowRadius, glow);

      // Vivid bulb body
      final bulb = Paint()..color = c.withOpacity((0.98 * twinkle).clamp(0.0, 1.0));
      canvas.drawCircle(Offset(bx, by), bulbRadius, bulb);

      // Bright incandescent core
      final core = Paint()
        ..color = Colors.white.withOpacity((0.82 * twinkle).clamp(0.0, 1.0));
      canvas.drawCircle(Offset(bx, by), bulbRadius * 0.42, core);
    }
  }

  /// 3rd Top Shape: Cascading Starlight & Crystal Curtain (`top=stars` / `curtain`)
  void _drawStarlightCurtain(Canvas canvas, Size size) {
    final yBase = topSafePadding + 3;
    final power = occasion.lightPower;
    final swayBoost = occasion.hasWind ? (2.5 * occasion.windPower) : 1.0;
    final sway = math.sin(elapsedSeconds * (occasion.hasWind ? 2.5 : 1.25)) *
        0.04 *
        swayBoost;

    final threadColors =
        occasion.lightColors ??
        const [
          Color(0xFFFDE68A),
          Color(0xFF00E5FF),
          Color(0xFFFF4081),
          Color(0xFF00E676),
          Color(0xFFFFFFFF),
        ];

    // Delicate arched top line
    final archPaint = Paint()
      ..color = Colors.white.withOpacity(0.42)
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;
    final archPath = Path()..moveTo(0, yBase);
    for (int i = 0; i < 6; i++) {
      final x1 = (i + 0.5) * (size.width / 6);
      final x2 = (i + 1.0) * (size.width / 6);
      archPath.quadraticBezierTo(x1, yBase + 7, x2, yBase);
    }
    canvas.drawPath(archPath, archPaint);

    // Smart layout: longer cascading crystal strands in the open gap (0.31..0.58),
    // shorter delicate drops above edges so logo & buttons remain untouched
    final strands = [
      (x: 0.08, len: 14.0, dir: 1.0, isStar: true),
      (x: 0.20, len: 18.0, dir: -0.8, isStar: false),
      (x: 0.32, len: 36.0, dir: 1.0, isStar: true),
      (x: 0.40, len: 50.0, dir: -0.7, isStar: false),
      (x: 0.48, len: 32.0, dir: 0.9, isStar: true),
      (x: 0.56, len: 44.0, dir: -1.0, isStar: false),
      (x: 0.68, len: 15.0, dir: 0.8, isStar: true),
      (x: 0.80, len: 13.0, dir: -0.9, isStar: false),
      (x: 0.92, len: 16.0, dir: 0.7, isStar: true),
    ];

    final strandCord = Paint()
      ..color = Colors.white.withOpacity(0.45)
      ..strokeWidth = 1.0;

    for (int i = 0; i < strands.length; i++) {
      final s = strands[i];
      final color = threadColors[i % threadColors.length];
      final sx = size.width * s.x;

      canvas.save();
      canvas.translate(sx, yBase + 2);
      canvas.rotate(sway * s.dir);

      canvas.drawLine(Offset.zero, Offset(0, s.len), strandCord);

      // Cascading micro-dewdrop beads along longer strands
      final beadCount = s.len >= 30 ? 3 : 1;
      for (int b = 1; b <= beadCount; b++) {
        final by = s.len * (b / (beadCount + 1));
        final beadWave =
            (0.4 + 0.6 * math.sin(elapsedSeconds * 4.2 - b * 0.9 + i * 0.8))
                .clamp(0.2, 1.0);
        canvas.drawCircle(
          Offset(0, by),
          1.7,
          Paint()..color = color.withOpacity(beadWave),
        );
      }

      // Tip star / crystal diamond
      final tipPulse =
          (0.5 + 0.5 * math.sin(elapsedSeconds * 3.1 + i * 1.3)).clamp(0.3, 1.0);
      canvas.translate(0, s.len);

      final haloColor = color.computeLuminance() < 0.06
          ? const Color(0xFF94A3B8)
          : color;
      final haloPaint = Paint()
        ..color = haloColor.withOpacity((0.46 * power * tipPulse).clamp(0.08, 0.95))
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          (7.0 * (0.7 + 0.35 * power)).clamp(3.0, 16.0),
        );
      canvas.drawCircle(Offset.zero, 9.5 * (0.8 + 0.25 * power), haloPaint);

      final tipPaint = Paint()
        ..color = color.withOpacity((0.96 * tipPulse).clamp(0.0, 1.0));
      final tipSize = (s.len >= 30 ? 7.2 : 5.5) * (0.9 + 0.12 * power);

      if (s.isStar) {
        _drawFourPointStar(canvas, tipSize, tipPaint);
      } else {
        // Faceted crystal diamond
        final diamond = Path()
          ..moveTo(0, -tipSize)
          ..lineTo(tipSize * 0.62, 0)
          ..lineTo(0, tipSize)
          ..lineTo(-tipSize * 0.62, 0)
          ..close();
        canvas.drawPath(diamond, tipPaint);
      }

      // White sparkling center
      canvas.drawCircle(
        Offset.zero,
        1.8,
        Paint()..color = Colors.white.withOpacity(tipPulse),
      );

      canvas.restore();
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
    // Soft icy concentric halo (zero blur pass per flake for smooth 60fps on old GPUs)
    canvas.drawCircle(
      Offset.zero,
      r * 1.15,
      Paint()
        ..color = const Color(0xFF93C5FD).withOpacity((alpha * 0.24).clamp(0.0, 1.0)),
    );
    canvas.drawCircle(
      Offset.zero,
      r * 0.78,
      Paint()..color = color.withOpacity((alpha * 0.68).clamp(0.0, 1.0)),
    );
    canvas.drawCircle(
      Offset.zero,
      r * 0.45,
      Paint()..color = Colors.white.withOpacity(alpha.clamp(0.0, 1.0)),
    );
  }

  void _drawBalloon(Canvas canvas, double r, Color color, double alpha) {
    final bodyRect = Rect.fromCenter(
      center: Offset.zero,
      width: r * 1.45,
      height: r * 1.78,
    );
    final bodyPaint = Paint()..color = color.withOpacity((0.88 * alpha).clamp(0.0, 1.0));
    canvas.drawOval(bodyRect, bodyPaint);

    // Subtle dark-tinted outline for contrast on light backgrounds
    final rimPaint = Paint()
      ..color = Colors.black.withOpacity((0.08 * alpha).clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawOval(bodyRect, rimPaint);

    // Glossy 3D highlight
    final shine = Paint()
      ..color = Colors.white.withOpacity((0.48 * alpha).clamp(0.0, 1.0));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-r * 0.26, -r * 0.34),
        width: r * 0.32,
        height: r * 0.56,
      ),
      shine,
    );

    // Small knot at bottom of balloon
    canvas.drawPath(
      Path()
        ..moveTo(-r * 0.14, r * 0.94)
        ..lineTo(r * 0.14, r * 0.94)
        ..lineTo(0, r * 0.84)
        ..close(),
      bodyPaint,
    );

    // Flowing string
    final stringPaint = Paint()
      ..color = const Color(0xFF94A3B8).withOpacity((0.72 * alpha).clamp(0.0, 1.0))
      ..strokeWidth = 1.15
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(0, r * 0.94)
        ..quadraticBezierTo(4.0, r * 1.38, -2.5, r * 1.88),
      stringPaint,
    );
  }

  /// Sunny Atmosphere: radiant glowing Sun + rotating light beams + warm screen brightness
  void _drawSunnyAtmosphere(Canvas canvas, Size size) {
    final power = occasion.lightPower.clamp(0.5, 2.0);
    final sunCenter = Offset(size.width * 0.45, topSafePadding + 28);
    final shimmer = 0.85 + 0.15 * math.sin(elapsedSeconds * 1.6);

    final screenBright = Paint()
      ..shader = ui.Gradient.radial(
        sunCenter,
        size.height * 0.95,
        [
          const Color(0xFFFFFBEB).withOpacity((0.36 * power * shimmer).clamp(0.1, 0.55)),
          const Color(0xFFFDE68A).withOpacity((0.18 * power).clamp(0.05, 0.35)),
          const Color(0xFFFEF3C7).withOpacity((0.06 * power).clamp(0.0, 0.14)),
          Colors.transparent,
        ],
        const [0.0, 0.25, 0.65, 1.0],
      );
    canvas.drawRect(Offset.zero & size, screenBright);

    const beamCount = 7;
    for (int i = 0; i < beamCount; i++) {
      final angle = (math.pi * 0.12) +
          (i * (math.pi * 0.76) / (beamCount - 1)) +
          math.sin(elapsedSeconds * 0.45 + i) * 0.05;
      final beamLength = size.height * 0.85;
      final halfWidth = 34.0 + (i % 2) * 18.0;
      final endCenter = Offset(
        sunCenter.dx + math.cos(angle) * beamLength,
        sunCenter.dy + math.sin(angle) * beamLength,
      );
      final perp = Offset(-math.sin(angle), math.cos(angle));
      final beamOpacity =
          ((0.055 + 0.035 * math.sin(elapsedSeconds * 1.3 + i * 1.2)) * power)
              .clamp(0.02, 0.14);

      final beamPath = Path()
        ..moveTo(sunCenter.dx, sunCenter.dy)
        ..lineTo(
          endCenter.dx - perp.dx * halfWidth,
          endCenter.dy - perp.dy * halfWidth,
        )
        ..lineTo(
          endCenter.dx + perp.dx * halfWidth,
          endCenter.dy + perp.dy * halfWidth,
        )
        ..close();

      final beamPaint = Paint()
        ..shader = ui.Gradient.linear(
          sunCenter,
          endCenter,
          [
            const Color(0xFFFEF08A).withOpacity(beamOpacity * 1.6),
            const Color(0xFFFDE68A).withOpacity(beamOpacity * 0.7),
            Colors.transparent,
          ],
          const [0.0, 0.45, 1.0],
        );
      canvas.drawPath(beamPath, beamPaint);
    }

    final outerHalo = Paint()
      ..color = const Color(0xFFFBBF24).withOpacity((0.36 * shimmer * power).clamp(0.1, 0.65))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawCircle(sunCenter, 34, outerHalo);

    final sunCore = Paint()
      ..shader = ui.Gradient.radial(
        sunCenter,
        20,
        [
          const Color(0xFFFFFFFF),
          const Color(0xFFFEF08A),
          const Color(0xFFF59E0B),
        ],
        const [0.0, 0.55, 1.0],
      );
    canvas.drawCircle(sunCenter, 17, sunCore);
  }

  /// Wind Atmosphere: flowing animated wind gust curves across the screen
  void _drawWindAtmosphere(Canvas canvas, Size size) {
    final windPower = occasion.windPower.clamp(0.4, 2.0);
    final windColor =
        (occasion.lightColors != null && occasion.lightColors!.isNotEmpty)
            ? occasion.lightColors!.first
            : const Color(0xFFE0F2FE);

    const streakCount = 6;
    for (int i = 0; i < streakCount; i++) {
      final speed = 0.28 + (i % 3) * 0.11;
      final t = (elapsedSeconds * speed + i * 0.23) % 1.0;
      final y = size.height * (0.14 + (i * 0.13));
      final startX = -size.width * 0.45 + t * (size.width * 1.75);
      final len = size.width * (0.28 + (i % 2) * 0.14);
      final fade = (math.sin(t * math.pi)).clamp(0.0, 1.0);
      final alpha = (0.28 * fade * windPower).clamp(0.0, 0.52);

      if (alpha <= 0.01) continue;

      final path = Path()
        ..moveTo(startX, y)
        ..cubicTo(
          startX + len * 0.35,
          y - 12,
          startX + len * 0.68,
          y + 12,
          startX + len,
          y - 3,
        );

      if (i.isEven) {
        path.arcToPoint(
          Offset(startX + len - 10, y - 14),
          radius: const Radius.circular(8),
          clockwise: false,
        );
      }

      final paint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(startX, y),
          Offset(startX + len, y),
          [
            windColor.withOpacity(0.0),
            Colors.white.withOpacity(alpha),
            windColor.withOpacity(alpha * 0.85),
            windColor.withOpacity(0.0),
          ],
          const [0.0, 0.3, 0.75, 1.0],
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 + (i % 2) * 0.8
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(path, paint);
    }
  }

  void _drawRaindrop(
    Canvas canvas,
    double length,
    Color color,
    double alpha,
    double cycle,
    bool hasWind,
  ) {
    final tilt = hasWind ? 0.34 : 0.14;
    final dx = length * tilt;
    final dy = length;

    final paint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(-dx, -dy),
        Offset.zero,
        [
          color.withOpacity(0.0),
          color.withOpacity((alpha * 0.85).clamp(0.0, 1.0)),
        ],
      )
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(-dx, -dy), Offset.zero, paint);

    if (cycle > 0.84) {
      final splashProgress = ((cycle - 0.84) / 0.12).clamp(0.0, 1.0);
      final ripplePaint = Paint()
        ..color = color.withOpacity(((1.0 - splashProgress) * 0.45).clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: 4.0 + splashProgress * 10.0,
          height: 1.5 + splashProgress * 3.5,
        ),
        ripplePaint,
      );
    }
  }

  void _drawSunMote(
    Canvas canvas,
    double r,
    Color color,
    double alpha,
    double phase,
  ) {
    final pulse = (0.45 + 0.55 * math.sin(elapsedSeconds * 2.4 + phase))
        .clamp(0.2, 1.0);
    canvas.drawCircle(
      Offset.zero,
      r * 1.45,
      Paint()..color = color.withOpacity((alpha * 0.28 * pulse).clamp(0.0, 1.0)),
    );
    canvas.drawCircle(
      Offset.zero,
      r * 0.58,
      Paint()..color = Colors.white.withOpacity((alpha * 0.85 * pulse).clamp(0.0, 1.0)),
    );
  }

  void _drawWindLeaf(Canvas canvas, double r, Color color, double alpha) {
    final leafPath = Path()
      ..moveTo(-r, 0)
      ..quadraticBezierTo(0, -r * 0.65, r, 0)
      ..quadraticBezierTo(0, r * 0.65, -r, 0)
      ..close();
    canvas.drawPath(
      leafPath,
      Paint()..color = color.withOpacity((alpha * 0.85).clamp(0.0, 1.0)),
    );
  }

  @override
  bool shouldRepaint(covariant _AmbientSeasonalPainter oldDelegate) =>
      oldDelegate.occasion != occasion ||
      oldDelegate.particles != particles ||
      oldDelegate.customImage != customImage ||
      oldDelegate.topSafePadding != topSafePadding;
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
      case OccasionType.rain:
        return const Icon(
          Icons.grain_rounded,
          color: Color(0xFFBAE6FD),
          size: 22,
        );
      case OccasionType.sun:
        return const Icon(
          Icons.wb_sunny_rounded,
          color: Color(0xFFFDE047),
          size: 24,
        );
      case OccasionType.wind:
        return const Icon(
          Icons.air_rounded,
          color: Color(0xFFE0F2FE),
          size: 22,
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

// =============================================================================
// 3. Wind Gust Screen Tremor Wrapper (Zero-Rebuild GPU Layer Sway for Wind Mode)
// =============================================================================

class WindSwayWrapper extends StatefulWidget {
  final bool enabled;
  final double intensity;
  final Widget child;

  const WindSwayWrapper({
    super.key,
    required this.enabled,
    this.intensity = 1.0,
    required this.child,
  });

  @override
  State<WindSwayWrapper> createState() => _WindSwayWrapperState();
}

class _WindSwayWrapperState extends State<WindSwayWrapper>
    with SingleTickerProviderStateMixin {
  Ticker? _ticker;
  final ValueNotifier<Offset> _offsetNotifier = ValueNotifier(Offset.zero);

  @override
  void initState() {
    super.initState();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant WindSwayWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled ||
        oldWidget.intensity != widget.intensity) {
      _syncTicker();
    }
  }

  void _syncTicker() {
    if (widget.enabled) {
      _ticker ??= createTicker((elapsed) {
        if (!mounted) return;
        final t = elapsed.inMicroseconds / 1000000.0;
        final power = widget.intensity.clamp(0.4, 2.0);
        final gustEnv =
            math.pow(0.5 + 0.5 * math.sin(t * 1.45), 2.2).toDouble();
        final dx =
            ((math.sin(t * 17.5) * 2.1 + math.sin(t * 9.2) * 1.2) * gustEnv +
                    math.sin(t * 2.2) * 1.1) *
                power;
        final dy = (math.cos(t * 14.0) * 0.95 * gustEnv) * power;
        _offsetNotifier.value = Offset(
          dx.clamp(-7.5, 7.5),
          dy.clamp(-4.0, 4.0),
        );
      });
      if (!_ticker!.isActive) {
        _ticker!.start();
      }
    } else {
      _ticker?.stop();
      if (_offsetNotifier.value != Offset.zero) {
        _offsetNotifier.value = Offset.zero;
      }
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _offsetNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    return ValueListenableBuilder<Offset>(
      valueListenable: _offsetNotifier,
      child: RepaintBoundary(child: widget.child),
      builder: (_, offset, child) {
        return Transform.translate(offset: offset, child: child);
      },
    );
  }
}
