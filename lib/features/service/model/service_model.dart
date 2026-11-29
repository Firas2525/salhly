import 'dart:convert';

class SubServiceModel {
  final int id;
  final String title;
  final String image;
  final bool isGolden;
  final List<String>? orderFields;
  final Map<String, String>? orderFieldTitles;

  SubServiceModel({
    required this.id,
    required this.title,
    required this.image,
    this.isGolden = false,
    this.orderFields,
    this.orderFieldTitles,
  });

  factory SubServiceModel.fromJson(dynamic raw) {
    if (raw is! Map) {
      return SubServiceModel(id: 0, title: '', image: '');
    }
    final Map<dynamic, dynamic> json = raw;

    List<String>? fields;
    dynamic rawFields = json['order_fields'];
    if (rawFields is String && rawFields.trim().startsWith('[')) {
      try {
        rawFields = jsonDecode(rawFields);
      } catch (_) {}
    }
    if (rawFields is List) {
      fields = rawFields
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    }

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
      image: json['image']?.toString() ?? "",
      isGolden: isGold,
      orderFields: fields,
      orderFieldTitles: fieldTitles,
    );
  }

  bool get hasCustomOrderFields =>
      orderFields != null && orderFields!.isNotEmpty;

  /// Returns whether a given field should be shown/used in the order form.
  bool isFieldVisible(String fieldKey) {
    if (!hasCustomOrderFields) return true;
    final normalized = fieldKey.trim().toLowerCase();
    return orderFields!.any((f) {
      final k = f.trim().toLowerCase();
      if (k == normalized) return true;
      if (normalized == 'full_name' &&
          (k == 'name' || k == 'fullname' || k == 'user_name')) {
        return true;
      }
      if (normalized == 'phone_number' &&
          (k == 'phone' || k == 'phonenumber' || k == 'mobile')) {
        return true;
      }
      if (normalized == 'files' &&
          (k == 'file' ||
              k == 'images' ||
              k == 'image' ||
              k == 'media' ||
              k == 'audio')) {
        return true;
      }
      if (normalized == 'description' &&
          (k == 'desc' || k == 'details' || k == 'notes' || k == 'note')) {
        return true;
      }
      if (normalized == 'address' &&
          (k == 'location' || k == 'street' || k == 'city')) {
        return true;
      }
      return false;
    });
  }

  /// Returns whether a given field is strictly required to submit the order.
  bool isFieldRequired(String fieldKey) {
    if (!hasCustomOrderFields) return true;
    return isFieldVisible(fieldKey);
  }

  /// Returns the custom title configured for this field, or defaultTitle if none.
  String getFieldTitle(String fieldKey, String defaultTitle) {
    if (orderFieldTitles == null || orderFieldTitles!.isEmpty) {
      return defaultTitle;
    }
    final normalized = fieldKey.trim().toLowerCase();
    for (final entry in orderFieldTitles!.entries) {
      final k = entry.key.trim().toLowerCase();
      if (k == normalized ||
          (normalized == 'full_name' &&
              (k == 'name' || k == 'fullname' || k == 'user_name')) ||
          (normalized == 'phone_number' &&
              (k == 'phone' || k == 'phonenumber' || k == 'mobile')) ||
          (normalized == 'files' &&
              (k == 'file' ||
                  k == 'images' ||
                  k == 'image' ||
                  k == 'media' ||
                  k == 'audio')) ||
          (normalized == 'description' &&
              (k == 'desc' ||
                  k == 'details' ||
                  k == 'notes' ||
                  k == 'note')) ||
          (normalized == 'address' &&
              (k == 'location' || k == 'street' || k == 'city'))) {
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
