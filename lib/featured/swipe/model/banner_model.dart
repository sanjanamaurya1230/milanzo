class PromoBanner {
  final int id;
  final String title;
  final String subtitle;
  final String? image;
  final String? icon;
  final bool isActive;
  final String? updatedAt;

  const PromoBanner({
    required this.id,
    required this.title,
    required this.subtitle,
    this.image,
    this.icon,
    required this.isActive,
    this.updatedAt,
  });

  String? get displayIconUrl {
    if (icon != null && icon!.trim().isNotEmpty) return icon!.trim();
    if (image != null && image!.trim().isNotEmpty) return image!.trim();
    return null;
  }

  String get dismissKey => '${id}_${updatedAt ?? ''}';

  factory PromoBanner.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0;

    return PromoBanner(
      id: id,
      title: (json['title'] ?? '').toString().trim(),
      subtitle: (json['subtitle'] ?? '').toString().trim(),
      image: json['image']?.toString(),
      icon: json['icon']?.toString(),
      isActive: json['is_active'] == true || json['is_active'] == 1,
      updatedAt: json['updated_at']?.toString(),
    );
  }
}
