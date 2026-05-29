// lib/features/auth/data/models/user_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.uid,
    required super.name,
    required super.email,
    required super.phone,
    super.photoUrl,
    super.city,
    super.district,
    super.neighborhood,
    super.lat,
    super.lng,
    super.fullAddress,
    super.rating,
    super.totalListings,
    super.totalSales,
    super.totalRatings,
    super.createdAt,
  });

  /// Firestore dökümanından UserModel oluşturur.
  factory UserModel.fromFirestore(String uid, Map<String, dynamic> data) {
    final geoPoint = data['location'] as GeoPoint?;
    return UserModel(
      uid: uid,
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      photoUrl: data['photoUrl'] as String?,
      city: data['city'] as String?,
      district: data['district'] as String?,
      neighborhood: data['neighborhood'] as String?,
      lat: geoPoint?.latitude,
      lng: geoPoint?.longitude,
      fullAddress: data['fullAddress'] as String?,
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      totalListings: (data['totalListings'] as num?)?.toInt() ?? 0,
      totalSales: (data['totalSales'] as num?)?.toInt() ?? 0,
      totalRatings: (data['totalRatings'] as num?)?.toInt() ?? 0,
      createdAt: _parseDate(data['createdAt']),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  /// Firestore'a yazılacak JSON haritası.
  Map<String, dynamic> toFirestore() {
    final map = <String, dynamic>{
      'name': name,
      'email': email,
      'phone': phone,
      'photoUrl': photoUrl,
      'city': city,
      'district': district,
      'neighborhood': neighborhood,
      'fullAddress': fullAddress,
      'rating': rating,
      'totalListings': totalListings,
      'totalSales': totalSales,
      'totalRatings': totalRatings,
      if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
    };
    if (lat != null && lng != null) {
      map['location'] = GeoPoint(lat!, lng!);
    }
    return map;
  }
}
