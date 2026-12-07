import 'dart:convert';

class SubServiceModel {
  final int id;
  final String title;
  final String? subServiceDescription;
  final String? notes;
  final String image;
  final bool isGolden;
  final List<String>? orderFields;
  final List<String>? optionalOrderFields;
  final Map<String, String>? orderFieldTitles;

  SubServiceModel({
    required this.id,
    required this.title,
    this.subServiceDescription,
    this.notes,
    required this.image,
    this.isGolden = false,
    this.orderFields,
    this.optionalOrderFields,
    this.orderFieldTitles,
  });

  static List<String>? _parseStringList(dynamic raw) {
    dynamic value = raw;
    if (value is String && value.trim().startsWith('[')) {
      try {
        value = jsonDecode(value);
      } catch (_) {}
    }
    if (value is List) {
      return value
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return null;
  }

  static String? _cleanOptionalText(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    if (text.isEmpty || text.toLowerCase() == 'null') return null;
    return text;
  }

  static bool _matchesKey(String candidate, String normalizedFieldKey) {
    final k = candidate.trim().toLowerCase();
    if (k == normalizedFieldKey) return true;
    if (normalizedFieldKey == 'full_name' &&
        (k == 'name' || k == 'fullname' || k == 'user_name')) {
      return true;
    }
    if (normalizedFieldKey == 'phone_number' &&
        (k == 'phone' || k == 'phonenumber' || k == 'mobile')) {
      return true;
    }
    if (normalizedFieldKey == 'files' &&
        (k == 'file' ||
            k == 'images' ||
            k == 'image' ||
            k == 'media' ||
            k == 'audio')) {
      return true;
    }
    if (normalizedFieldKey == 'description' &&
        (k == 'desc' || k == 'details' || k == 'notes' || k == 'note')) {
      return true;
    }
    if (normalizedFieldKey == 'address' &&
        (k == 'location' || k == 'street' || k == 'city')) {
      return true;
    }
    return false;
  }

  factory SubServiceModel.fromJson(dynamic raw) {
    if (raw is! Map) {
      return SubServiceModel(id: 0, title: '', image: '');
    }
    final Map<dynamic, dynamic> json = raw;

    final List<String>? fields = _parseStringList(json['order_fields']);
    final List<String>? optionalFields =
        _parseStringList(json['optional_order_fields']);

    Map<String, String>? fieldTitles;
    dynamic rawTitles = json['order_field_titles'];
    if (rawTitles is String && rawTitles.trim().startsWith('{')) {
      try {
        rawTitles = jsonDecode(rawTitles);
      } catch (_) {}
    }
    if (rawTitles is Map) {
      fieldTitles = {};
      rawTitles.forEach((k, v) {
        if (k != null && v != null) {
          fieldTitles![k.toString().trim()] = v.toString();
        }
      });
    }

    final dynamic goldenVal = json['is_golden'];
    final bool isGold = goldenVal == true ||
        goldenVal == 1 ||
        goldenVal?.toString() == '1' ||
        goldenVal?.toString().toLowerCase() == 'true';

    return SubServiceModel(
      id: json['id'] is int
          ? json['id']
          : (int.tryParse(json['id']?.toString() ?? '0') ?? 0),
      title: json['title']?.toString() ?? json['name']?.toString() ?? "",
      subServiceDescription: _cleanOptionalText(json['sub_service_description']),
      notes: _cleanOptionalText(json['notes']),
      image: json['image']?.toString() ?? "",
      isGolden: isGold,
      orderFields: fields,
      optionalOrderFields: optionalFields,
      orderFieldTitles: fieldTitles,
    );
  }

  bool get hasCustomOrderFields =>
      (orderFields != null && orderFields!.isNotEmpty) ||
      (optionalOrderFields != null && optionalOrderFields!.isNotEmpty);

  /// Returns whether a given field is marked as optional in optional_order_fields.
  bool isFieldOptional(String fieldKey) {
    if (optionalOrderFields == null || optionalOrderFields!.isEmpty) {
      return false;
    }
    final normalized = fieldKey.trim().toLowerCase();
    return optionalOrderFields!.any((f) => _matchesKey(f, normalized));
  }

  /// Returns whether a given field should be shown/used in the order form.
  bool isFieldVisible(String fieldKey) {
    if (!hasCustomOrderFields) return true;
    final normalized = fieldKey.trim().toLowerCase();
    final inOrderFields =
        orderFields != null &&
        orderFields!.any((f) => _matchesKey(f, normalized));
    return inOrderFields || isFieldOptional(fieldKey);
  }

  /// Returns whether a given field is strictly required to submit the order.
  bool isFieldRequired(String fieldKey) {
    if (!hasCustomOrderFields) return true;
    return isFieldVisible(fieldKey) && !isFieldOptional(fieldKey);
  }

  /// Returns the custom title configured for this field, or defaultTitle if none.
  String getFieldTitle(String fieldKey, String defaultTitle) {
    if (orderFieldTitles == null || orderFieldTitles!.isEmpty) {
      return defaultTitle;
    }
    final normalized = fieldKey.trim().toLowerCase();
    for (final entry in orderFieldTitles!.entries) {
      if (_matchesKey(entry.key, normalized)) {
        if (entry.value.trim().isNotEmpty) {
          return entry.value.trim();
        }
      }
    }
    return defaultTitle;
  }

  String get fullImageUrl {
    if (image.isEmpty) return '';
    if (image.startsWith('http://') || image.startsWith('https://')) return image;
    final clean = image.startsWith('/') ? image.substring(1) : image;
    if (clean.startsWith('storage/')) {
      return 'https://www.salhly.lareenmedco.com/$clean';
    }
    return 'https://www.salhly.lareenmedco.com/storage/$clean';
  }
}
