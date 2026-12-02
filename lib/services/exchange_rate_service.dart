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
  static const String _ratesUrl = 'https://sypnow.com/api/v1/rates/latest';
  static const String _cacheRateKey = 'usd_syp_highest_rate';
  static const String _cacheUpdatedKey = 'usd_syp_last_updated';

  static final NumberFormat _intFormatter = NumberFormat('#,##0', 'en_US');
  static final NumberFormat _decFormatter = NumberFormat('#,##0.##', 'en_US');

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) {
      return double.tryParse(value.trim());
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

  /// Fetches live USD_SYP exchange rate from sypnow.com and returns the highest rate.
  static Future<ExchangeRateData?> fetchUsdSypHighestRate() async {
    try {
      final response = await http
          .get(
            Uri.parse(_ratesUrl),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map &&
            decoded['success'] == true &&
            decoded['data'] is List) {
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

          if (usdItem != null) {
            final buy = _parseDouble(usdItem['buy']) ?? 0;
            final sell = _parseDouble(usdItem['sell']) ?? 0;
            final mid = _parseDouble(usdItem['mid']) ?? 0;
            final highest = math.max(buy, math.max(sell, mid));

            if (highest > 0) {
              final meta = decoded['meta'] is Map
                  ? Map<String, dynamic>.from(decoded['meta'])
                  : null;
              final lastUpdated =
                  (usdItem['timestamp'] ?? meta?['lastUpdated'])?.toString();
              final unit = meta?['unit']?.toString() ?? 'SYP_NEW';

              try {
                await App.prefs.setDouble(_cacheRateKey, highest);
                if (lastUpdated != null) {
                  await App.prefs.setString(_cacheUpdatedKey, lastUpdated);
                }
              } catch (_) {}

              return ExchangeRateData(
                buy: buy,
                sell: sell,
                mid: mid,
                highestRate: highest,
                lastUpdated: lastUpdated,
                unit: unit,
              );
            }
          }
        }
      }
    } catch (_) {}

    return getCachedRate();
  }

  /// Normalizes Arabic-Indic digits and extracts numeric USD price from raw string.
  static double? parseUsdPrice(String rawPrice) {
    if (rawPrice.trim().isEmpty) return null;
    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var normalized = rawPrice.trim();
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
  static String formatUsdPrice(String rawPrice) {
    final value = parseUsdPrice(rawPrice);
    if (value != null) {
      final isWhole = value == value.roundToDouble();
      final formatted = isWhole
          ? _intFormatter.format(value.round())
          : _decFormatter.format(value);
      return '$formatted \$';
    }
    final trimmed = rawPrice.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.contains('\$') ? trimmed : '$trimmed \$';
  }

  /// Converts a raw USD price string to Syrian Pounds using the highest rate.
  static String? formatSypFromUsd(String rawPrice, double? usdToSypRate) {
    if (usdToSypRate == null || usdToSypRate <= 0) return null;
    final usd = parseUsdPrice(rawPrice);
    if (usd == null) return null;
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
