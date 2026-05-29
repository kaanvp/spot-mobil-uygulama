// lib/features/item_requests/data/models/item_request_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/item_request_entity.dart';

class ItemRequestModel extends ItemRequestEntity {
  const ItemRequestModel({
    required super.id,
    required super.requesterId,
    required super.requesterName,
    super.requesterPhotoUrl,
    required super.title,
    required super.description,
    required super.category,
    super.maxBudget,
    required super.city,
    required super.district,
    super.neighborhood,
    required super.lat,
    required super.lng,
    required super.radiusKm,
    required super.createdAt,
    required super.expiresAt,
    super.isActive,
    super.responseCount,
  });

  factory ItemRequestModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final geoPoint = data['location'] as GeoPoint?;

    return ItemRequestModel(
      id: doc.id,
      requesterId: data['requesterId'] ?? '',
      requesterName: data['requesterName'] ?? '',
      requesterPhotoUrl: data['requesterPhotoUrl'],
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      category: data['category'] ?? '',
      maxBudget: (data['maxBudget'] as num?)?.toDouble(),
      city: data['city'] ?? '',
      district: data['district'] ?? '',
      neighborhood: data['neighborhood'],
      lat: geoPoint?.latitude ?? 0.0,
      lng: geoPoint?.longitude ?? 0.0,
      radiusKm: (data['radiusKm'] as num?)?.toDouble() ?? 10.0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expiresAt: (data['expiresAt'] as Timestamp?)?.toDate() ?? DateTime.now().add(const Duration(days: 7)),
      isActive: data['isActive'] ?? true,
      responseCount: data['responseCount'] ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'requesterId': requesterId,
      'requesterName': requesterName,
      'requesterPhotoUrl': requesterPhotoUrl,
      'title': title,
      'description': description,
      'category': category,
      'maxBudget': maxBudget,
      'city': city,
      'district': district,
      'neighborhood': neighborhood,
      'location': GeoPoint(lat, lng),
      'radiusKm': radiusKm,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
      'isActive': isActive,
      'responseCount': responseCount,
    };
  }
}
