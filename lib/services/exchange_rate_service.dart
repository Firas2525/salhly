import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../app.dart';

class ExchangeRateData {
  final double buy;
  final double sell;
  final double mid;
  final double highestRate;
  final String? lastUpdated;
  final String unit;

  const ExchangeRateData({
    required this.buy,
    required this.sell,
    required this.mid,
    required this.highestRate,
    this.lastUpdated,
    this.unit = 'SYP_NEW',
  });
}

class ExchangeRateService {
  static const String _sypNowUrl = 'https://sypnow.com/api/v1/rates/latest';
  static const String _liraNewsUrl =
      'https://liranews.info/api/public/v1/price/usdsypd';
  static const String _theRatesApiUrl =
      'https://theratesapi.com/api/latest?base=SYP';
  static const Duration _requestTimeout = Duration(seconds: 8);

  static const String _cacheRateKey = 'usd_syp_highest_rate';
  static const String _cacheUpdatedKey = 'usd_syp_last_updated';

  static final NumberFormat _intFormatter = NumberFormat('#,##0', 'en_US');
  static final NumberFormat _decFormatter = NumberFormat('#,##0.##', 'en_US');

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) {
      final d = value.toDouble();
      return d.isFinite ? d : null;
    }
    if (value is String) {
      final d = double.tryParse(value.trim());
      return (d != null && d.isFinite) ? d : null;
    }
    return null;
  }

  /// Returns cached USD->SYP highest rate if available.
  static ExchangeRateData? getCachedRate() {
    try {
      final cachedRate = App.prefs.getDouble(_cacheRateKey);
      if (cachedRate != null && cachedRate > 0) {
        final updated = App.prefs.getString(_cacheUpdatedKey);
        return ExchangeRateData(
          buy: cachedRate,
          sell: cachedRate,
          mid: cachedRate,
          highestRate: cachedRate,
          lastUpdated: updated,
        );
      }
    } catch (_) {}
    return null;
  }

  static Future<void> _saveToCache(ExchangeRateData data) async {
    try {
      await App.prefs.setDouble(_cacheRateKey, data.highestRate);
      if (data.lastUpdated != null && data.lastUpdated!.trim().isNotEmpty) {
        await App.prefs.setString(_cacheUpdatedKey, data.lastUpdated!);
      }
    } catch (_) {}
  }

  static Future<dynamic> _fetchJson(String url) async {
    final response = await http
        .get(
          Uri.parse(url),
          headers: const {'Accept': 'application/json'},
        )
        .timeout(_requestTimeout);
    if (response.statusCode != 200) return null;
    return jsonDecode(response.body);
  }

  static ExchangeRateData? _parseSypNow(dynamic decoded) {
    if (decoded is! Map ||
        decoded['success'] != true ||
        decoded['data'] is! List) {
      return null;
    }
    final List<dynamic> ratesList = decoded['data'];
    Map<String, dynamic>? usdItem;

    for (final item in ratesList) {
      if (item is Map) {
        final pair = item['pair']?.toString().toUpperCase() ?? '';
        final base = item['base']?.toString().toUpperCase() ?? '';
        final quote = item['quote']?.toString().toUpperCase() ?? '';
        if (pair == 'USD_SYP' || (base == 'USD' && quote == 'SYP')) {
          usdItem = Map<String, dynamic>.from(item);
          break;
        }
      }
    }

    if (usdItem == null) return null;

    final buy = _parseDouble(usdItem['buy']) ?? 0;
    final sell = _parseDouble(usdItem['sell']) ?? 0;
    final mid = _parseDouble(usdItem['mid']) ?? 0;
    final highest = math.max(buy, math.max(sell, mid));
    if (highest <= 0) return null;

    final meta = decoded['meta'] is Map
        ? Map<String, dynamic>.from(decoded['meta'])
        : null;
    final lastUpdated =
        (usdItem['timestamp'] ?? meta?['lastUpdated'])?.toString();
    final unit = meta?['unit']?.toString() ?? 'SYP_NEW';

    return ExchangeRateData(
      buy: buy > 0 ? buy : highest,
      sell: sell > 0 ? sell : highest,
      mid: mid > 0 ? mid : highest,
      highestRate: highest,
      lastUpdated: lastUpdated,
      unit: unit,
    );
  }

  static ExchangeRateData? _parseLiraNews(dynamic decoded) {
    if (decoded is! Map) return null;
    final rawItem = decoded['usdsypd'];
    if (rawItem is! Map) return null;

    final buy = _parseDouble(rawItem['buy']) ?? 0;
    final sell = _parseDouble(rawItem['sell']) ?? 0;
    final value = _parseDouble(rawItem['value']) ?? 0;
    final lastClose = _parseDouble(rawItem['last_close']) ?? 0;

    var highest = math.max(buy, math.max(sell, value));
    if (highest <= 0) {
      highest = lastClose;
    }
    if (highest <= 0) return null;

    final lastUpdated = rawItem['price_updated_at']?.toString();
    return ExchangeRateData(
      buy: buy > 0 ? buy : highest,
      sell: sell > 0 ? sell : highest,
      mid: value > 0 ? value : highest,
      highestRate: highest,
      lastUpdated: lastUpdated,
      unit: 'SYP_NEW',
    );
  }

  static ExchangeRateData? _parseTheRatesApi(dynamic decoded) {
    if (decoded is! Map) return null;
    final base = decoded['base']?.toString().toUpperCase().trim() ?? 'SYP';
    if (base != 'SYP') return null;

    final rates = decoded['rates'];
    if (rates is! Map) return null;

    final usdPerSyp = _parseDouble(rates['USD']);
    if (usdPerSyp == null || usdPerSyp <= 0) return null;

    final rawSypPerUsd = 1.0 / usdPerSyp;
    if (!rawSypPerUsd.isFinite || rawSypPerUsd <= 0) return null;

    final sypPerUsd = (rawSypPerUsd * 100).round() / 100.0;
    final lastUpdated = decoded['date']?.toString();

    return ExchangeRateData(
      buy: sypPerUsd,
      sell: sypPerUsd,
      mid: sypPerUsd,
      highestRate: sypPerUsd,
      lastUpdated: lastUpdated,
      unit: 'SYP_NEW',
    );
  }

  /// Fetches live USD_SYP exchange rate with multi-API fallback, then caches it.
  static Future<ExchangeRateData?> fetchUsdSypHighestRate() async {
    final providers = <(String url, ExchangeRateData? Function(dynamic) parser)>[
      (_sypNowUrl, _parseSypNow),
      (_liraNewsUrl, _parseLiraNews),
      (_theRatesApiUrl, _parseTheRatesApi),
    ];

    for (final (url, parser) in providers) {
      try {
        final decoded = await _fetchJson(url);
        if (decoded == null) continue;
        final rateData = parser(decoded);
        if (rateData != null && rateData.highestRate > 0) {
          await _saveToCache(rateData);
          return rateData;
        }
      } catch (_) {
        // Move cleanly to the next exchange-rate provider
      }
    }

    return getCachedRate();
  }

  /// Normalizes Arabic-Indic digits and extracts numeric USD price from raw string.
  static double? parseUsdPrice(String? rawPrice) {
    final trimmed = (rawPrice ?? '').trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return null;
    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var normalized = trimmed;
    for (int i = 0; i < arabicDigits.length; i++) {
      normalized = normalized.replaceAll(arabicDigits[i], '$i');
    }
    // Remove commas, currency symbols, and non-numeric characters except dot
    normalized = normalized.replaceAll(',', '').replaceAll('،', '');
    final match = RegExp(r'\d+(?:\.\d+)?').firstMatch(normalized);
    if (match == null) return null;
    return double.tryParse(match.group(0)!);
  }

  /// Formats a raw offer price string with `$` currency symbol (e.g., `250 $`).
  static String formatUsdPrice(String? rawPrice) {
    final trimmed = (rawPrice ?? '').trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return '';
    final value = parseUsdPrice(trimmed);
    if (value != null) {
      if (value <= 0) return '';
      final isWhole = value == value.roundToDouble();
      final formatted = isWhole
          ? _intFormatter.format(value.round())
          : _decFormatter.format(value);
      return '$formatted \$';
    }
    return trimmed.contains('\$') ? trimmed : '$trimmed \$';
  }

  /// Converts a raw USD price string to Syrian Pounds using the highest rate.
  static String? formatSypFromUsd(String? rawPrice, double? usdToSypRate) {
    if (usdToSypRate == null || usdToSypRate <= 0) return null;
    final usd = parseUsdPrice(rawPrice);
    if (usd == null || usd <= 0) return null;
    final sypAmount = (usd * usdToSypRate).round();
    return '${_intFormatter.format(sypAmount)} ل.س';
  }

  /// Formats the exchange rate value neatly (e.g., `152.75` or `153`).
  static String formatRateValue(double rate) {
    if (rate == rate.roundToDouble()) {
      return _intFormatter.format(rate.round());
    }
    return _decFormatter.format(rate);
  }
}
