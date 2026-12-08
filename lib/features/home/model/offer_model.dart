bool _parseBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final normalized = value.toLowerCase().trim();
    return normalized == 'true' || normalized == '1';
  }
  return false;
}

int _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is bool) return value ? 1 : 0;
  if (value is num) return value.toInt();
  if (value is String) {
    return int.tryParse(value.trim()) ?? 0;
  }
  return 0;
}

String _parseString(dynamic value) {
  if (value == null) return '';
  final str = value.toString().trim();
  if (str.toLowerCase() == 'null') return '';
  return str;
}

bool _hasPositiveOrValidPrice(String raw) {
  final cleaned = raw.trim();
  if (cleaned.isEmpty) return false;
  final numeric = double.tryParse(cleaned.replaceAll(',', ''));
  if (numeric != null) {
    return numeric > 0;
  }
  return true;
}

class OfferImage {
  final int id;
  final String image;
  final String imageUrl;

  OfferImage({required this.id, required this.image, required this.imageUrl});

  bool get hasValidUrl => imageUrl.trim().isNotEmpty;

  factory OfferImage.fromJson(dynamic raw) {
    final json = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    final image = _parseString(json['image']);
    var imageUrl = _parseString(json['image_url']);
    if (imageUrl.isEmpty &&
        (image.startsWith('http://') || image.startsWith('https://'))) {
      imageUrl = image;
    }
    return OfferImage(
      id: _parseInt(json['id']),
      image: image,
      imageUrl: imageUrl,
    );
  }
}

class Offer {
  final int id;
  final String name;
  final String description;
  final String oldPrice;
  final String newPrice;
  final String whatsapp;
  final String phone;
  final int status;
  final bool isSold;
  final bool isUsed;
  final bool isOffer;
  final List<OfferImage> images;

  Offer({
    required this.id,
    required this.name,
    required this.description,
    required this.oldPrice,
    required this.newPrice,
    required this.whatsapp,
    required this.phone,
    required this.status,
    required this.isSold,
    this.isUsed = false,
    this.isOffer = false,
    required this.images,
  });

  bool get hasName => name.trim().isNotEmpty;
  bool get hasDescription => description.trim().isNotEmpty;
  bool get hasOldPrice => _hasPositiveOrValidPrice(oldPrice);
  bool get hasNewPrice => _hasPositiveOrValidPrice(newPrice);
  bool get hasPhone => phone.trim().isNotEmpty;
  bool get hasWhatsapp => whatsapp.trim().isNotEmpty;
  List<OfferImage> get validImages =>
      images.where((img) => img.hasValidUrl).toList();
  String get primaryImageUrl {
    final valid = validImages;
    return valid.isNotEmpty ? valid.first.imageUrl : '';
  }

  factory Offer.fromJson(dynamic raw) {
    final json = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    final rawImages = json['images'];
    final parsedImages = rawImages is List
        ? rawImages
            .whereType<Map>()
            .map((e) => OfferImage.fromJson(e))
            .where((img) => img.hasValidUrl)
            .toList()
        : <OfferImage>[];

    return Offer(
      id: _parseInt(json['id']),
      name: _parseString(json['name']),
      description: _parseString(json['description']),
      oldPrice: _parseString(json['old_price']),
      newPrice: _parseString(json['new_price']),
      whatsapp: _parseString(json['whatsapp']),
      phone: _parseString(json['phone']),
      status: _parseInt(json['status']),
      isSold: _parseBool(json['is_sold']),
      isUsed: _parseBool(json['is_used']),
      isOffer: _parseBool(json['is_offer']),
      images: parsedImages,
    );
  }
}
