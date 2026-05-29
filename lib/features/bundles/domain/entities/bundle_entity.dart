// lib/features/bundles/domain/entities/bundle_entity.dart

class BundleItemEntity {
  final String id;
  final String title;
  final String category;
  final double price;
  final List<String> imageUrls;
  final String? description;
  final bool isSold;

  const BundleItemEntity({
    required this.id,
    required this.title,
    required this.category,
    required this.price,
    required this.imageUrls,
    this.description,
    this.isSold = false,
  });

  String get primaryImage => imageUrls.isNotEmpty ? imageUrls.first : '';
}

class BundleEntity {
  final String id;
  final String sellerId;
  final String sellerName;
  final String? sellerPhone;
  final String? sellerPhotoUrl;
  final String title;
  final String description;
  final double totalPrice;      // Satıcının belirlediği paket fiyatı
  final double originalPrice;   // Ürün fiyatları toplamı
  final String city;
  final String district;
  final String? neighborhood;
  final String? fullAddress;
  final double lat;
  final double lng;
  final List<BundleItemEntity> items;
  final DateTime createdAt;
  final DateTime? expiresAt;
  final bool isActive;
  final int viewCount;

  const BundleEntity({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    this.sellerPhone,
    this.sellerPhotoUrl,
    required this.title,
    required this.description,
    required this.totalPrice,
    required this.originalPrice,
    required this.city,
    required this.district,
    this.neighborhood,
    this.fullAddress,
    required this.lat,
    required this.lng,
    required this.items,
    required this.createdAt,
    this.expiresAt,
    this.isActive = true,
    this.viewCount = 0,
  });

  /// Kapak görseli: ilk ürünün ilk fotoğrafı
  String get coverImageUrl {
    for (final item in items) {
      if (item.imageUrls.isNotEmpty) return item.imageUrls.first;
    }
    return '';
  }

  /// İndirim yüzdesi
  int get discountPercent {
    if (originalPrice <= 0) return 0;
    return (((originalPrice - totalPrice) / originalPrice) * 100).round();
  }

  /// Aktif (satılmamış) ürün sayısı
  int get activeItemCount => items.where((i) => !i.isSold).length;

  String get locationLabel {
    final parts = [neighborhood, district, city]
        .where((e) => e != null && e.isNotEmpty)
        .toList();
    return parts.join(', ');
  }
}
