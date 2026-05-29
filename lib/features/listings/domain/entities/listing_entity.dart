// lib/features/listings/domain/entities/listing_entity.dart

class ListingEntity {
  final String id;
  final String sellerId;
  final String sellerName;
  final String? sellerPhone;
  final String? sellerPhotoUrl;
  final String title;
  final String description;
  final double price;
  final String category;
  final String city;
  final String district;
  final String? neighborhood;
  final String? street;
  final String? fullAddress;
  final double lat;
  final double lng;
  final List<String> imageUrls;
  final DateTime createdAt;
  final bool isActive;
  final bool isSold;

  const ListingEntity({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    this.sellerPhone,
    this.sellerPhotoUrl,
    required this.title,
    required this.description,
    required this.price,
    required this.category,
    required this.city,
    required this.district,
    this.neighborhood,
    this.street,
    this.fullAddress,
    required this.lat,
    required this.lng,
    required this.imageUrls,
    required this.createdAt,
    this.isActive = true,
    this.isSold = false,
  });

  String get primaryImage =>
      imageUrls.isNotEmpty ? imageUrls.first : '';

  String get locationLabel {
    final parts = [street, neighborhood, district, city].where((e) => e != null && e.isNotEmpty).toList();
    return parts.join(', ');
  }
}
