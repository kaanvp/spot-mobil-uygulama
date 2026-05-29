// lib/features/item_requests/domain/entities/item_request_entity.dart

class ItemRequestEntity {
  final String id;
  final String requesterId;
  final String requesterName;
  final String? requesterPhotoUrl;
  final String title;
  final String description;
  final String category;
  final double? maxBudget;
  final String city;
  final String district;
  final String? neighborhood;
  final double lat;
  final double lng;
  final double radiusKm;
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool isActive;
  final int responseCount;

  const ItemRequestEntity({
    required this.id,
    required this.requesterId,
    required this.requesterName,
    this.requesterPhotoUrl,
    required this.title,
    required this.description,
    required this.category,
    this.maxBudget,
    required this.city,
    required this.district,
    this.neighborhood,
    required this.lat,
    required this.lng,
    required this.radiusKm,
    required this.createdAt,
    required this.expiresAt,
    this.isActive = true,
    this.responseCount = 0,
  });

  String get locationLabel {
    final parts = [neighborhood, district, city].where((e) => e != null && e.isNotEmpty).toList();
    return parts.join(', ');
  }
}
