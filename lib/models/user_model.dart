class UserModel {
  final int id;
  final String? name;
  final String? phone;
  final String? email;
  final String? address;
  final String? image;
  final String? createdAt;
  final String? updatedAt;

  UserModel({
    required this.id,
    this.name,
    this.phone,
    this.email,
    this.address,
    this.image,
    this.createdAt,
    this.updatedAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawImage =
        json['image_url'] ?? json['image'] ?? json['avatar'] ?? json['photo'];
    return UserModel(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString(),
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      address: (json['address'] ??
              json['location'] ??
              json['full_address'] ??
              json['city'])
          ?.toString(),
      image: normalizeImageUrl(rawImage?.toString()),
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }

  /// Normalizes a raw image path or URL from the backend into a valid full URL,
  /// or returns `null` if no valid image is present.
  static String? normalizeImageUrl(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return null;

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      final lower = trimmed.toLowerCase();
      if (lower.endsWith('/storage') ||
          lower.endsWith('/storage/') ||
          lower.endsWith('/null')) {
        return null;
      }
      return trimmed;
    }

    final cleaned = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    if (cleaned.isEmpty ||
        cleaned.toLowerCase() == 'storage' ||
        cleaned.toLowerCase() == 'storage/') {
      return null;
    }
    if (cleaned.startsWith('storage/')) {
      return 'https://www.salhly.lareenmedco.com/$cleaned';
    }
    return 'https://www.salhly.lareenmedco.com/storage/$cleaned';
  }

  String? get fullImageUrl => normalizeImageUrl(image);

  bool get hasImage => fullImageUrl != null;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'address': address,
      'image': image,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
