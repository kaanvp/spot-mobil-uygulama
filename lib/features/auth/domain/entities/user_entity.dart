// lib/features/auth/domain/entities/user_entity.dart

class UserEntity {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String? photoUrl;
  final String? city;
  final String? district;
  final String? neighborhood;
  final double? lat;
  final double? lng;
  final String? fullAddress;
  final double rating;
  final int totalListings;
  final int totalSales;
  final int totalRatings;
  final DateTime? createdAt;

  const UserEntity({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    this.photoUrl,
    this.city,
    this.district,
    this.neighborhood,
    this.lat,
    this.lng,
    this.fullAddress,
    this.rating = 0.0,
    this.totalListings = 0,
    this.totalSales = 0,
    this.totalRatings = 0,
    this.createdAt,
  });

  String get locationLabel {
    final parts = [district, city].where((e) => e != null && e.isNotEmpty).toList();
    return parts.isNotEmpty ? parts.join(', ') : 'Konum belirtilmemiş';
  }

  UserEntity copyWith({
    String? uid,
    String? name,
    String? email,
    String? phone,
    String? photoUrl,
    String? city,
    String? district,
    String? neighborhood,
    double? lat,
    double? lng,
    String? fullAddress,
    double? rating,
    int? totalListings,
    int? totalSales,
    int? totalRatings,
    DateTime? createdAt,
  }) {
    return UserEntity(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      city: city ?? this.city,
      district: district ?? this.district,
      neighborhood: neighborhood ?? this.neighborhood,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      fullAddress: fullAddress ?? this.fullAddress,
      rating: rating ?? this.rating,
      totalListings: totalListings ?? this.totalListings,
      totalSales: totalSales ?? this.totalSales,
      totalRatings: totalRatings ?? this.totalRatings,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
