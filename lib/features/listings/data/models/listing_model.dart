// lib/features/listings/data/models/listing_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/listing_entity.dart';

class ListingModel extends ListingEntity {
  const ListingModel({
    required super.id,
    required super.sellerId,
    required super.sellerName,
    super.sellerPhone,
    super.sellerPhotoUrl,
    required super.title,
    required super.description,
    required super.price,
    required super.category,
    required super.city,
    required super.district,
    super.neighborhood,
    super.street,
    super.fullAddress,
    required super.lat,
    required super.lng,
    required super.imageUrls,
    required super.createdAt,
    super.isActive,
    super.isSold,
  });

  factory ListingModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final geoPoint = data['location'] as GeoPoint?;
    return ListingModel(
      id: doc.id,
      sellerId: data['sellerId'] as String? ?? '',
      sellerName: data['sellerName'] as String? ?? '',
      sellerPhone: data['sellerPhone'] as String?,
      sellerPhotoUrl: data['sellerPhotoUrl'] as String?,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0.0,
      category: data['category'] as String? ?? '',
      city: data['city'] as String? ?? '',
      district: data['district'] as String? ?? '',
      neighborhood: data['neighborhood'] as String?,
      street: data['street'] as String?,
      fullAddress: data['fullAddress'] as String?,
      lat: geoPoint?.latitude ?? 0.0,
      lng: geoPoint?.longitude ?? 0.0,
      imageUrls: List<String>.from(data['imageUrls'] as List? ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: data['isActive'] as bool? ?? true,
      isSold: data['isSold'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'sellerId': sellerId,
      'sellerName': sellerName,
      'sellerPhone': sellerPhone,
      'sellerPhotoUrl': sellerPhotoUrl,
      'title': title,
      'description': description,
      'price': price,
      'category': category,
      'city': city,
      'district': district,
      'neighborhood': neighborhood,
      'street': street,
      'fullAddress': fullAddress,
      'location': GeoPoint(lat, lng),
      'imageUrls': imageUrls,
      'createdAt': Timestamp.fromDate(createdAt),
      'isActive': isActive,
      'isSold': isSold,
    };
  }
}
