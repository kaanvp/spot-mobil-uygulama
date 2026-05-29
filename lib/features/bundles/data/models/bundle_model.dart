// lib/features/bundles/data/models/bundle_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/bundle_entity.dart';

class BundleItemModel extends BundleItemEntity {
  const BundleItemModel({
    required super.id,
    required super.title,
    required super.category,
    required super.price,
    required super.imageUrls,
    super.description,
    super.isSold,
  });

  factory BundleItemModel.fromMap(Map<String, dynamic> map) {
    return BundleItemModel(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      category: map['category'] ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      imageUrls: List<String>.from(map['imageUrls'] ?? []),
      description: map['description'],
      isSold: map['isSold'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'price': price,
      'imageUrls': imageUrls,
      'description': description,
      'isSold': isSold,
    };
  }
}

class BundleModel extends BundleEntity {
  const BundleModel({
    required super.id,
    required super.sellerId,
    required super.sellerName,
    super.sellerPhone,
    super.sellerPhotoUrl,
    required super.title,
    required super.description,
    required super.totalPrice,
    required super.originalPrice,
    required super.city,
    required super.district,
    super.neighborhood,
    super.fullAddress,
    required super.lat,
    required super.lng,
    required super.items,
    required super.createdAt,
    super.expiresAt,
    super.isActive,
    super.viewCount,
  });

  factory BundleModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final geoPoint = data['location'] as GeoPoint?;
    final itemsData = data['items'] as List<dynamic>? ?? [];

    return BundleModel(
      id: doc.id,
      sellerId: data['sellerId'] ?? '',
      sellerName: data['sellerName'] ?? '',
      sellerPhone: data['sellerPhone'],
      sellerPhotoUrl: data['sellerPhotoUrl'],
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      totalPrice: (data['totalPrice'] as num?)?.toDouble() ?? 0.0,
      originalPrice: (data['originalPrice'] as num?)?.toDouble() ?? 0.0,
      city: data['city'] ?? '',
      district: data['district'] ?? '',
      neighborhood: data['neighborhood'],
      fullAddress: data['fullAddress'],
      lat: geoPoint?.latitude ?? 0.0,
      lng: geoPoint?.longitude ?? 0.0,
      items: itemsData.map((e) => BundleItemModel.fromMap(e as Map<String, dynamic>)).toList(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expiresAt: (data['expiresAt'] as Timestamp?)?.toDate(),
      isActive: data['isActive'] ?? true,
      viewCount: data['viewCount'] ?? 0,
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
      'totalPrice': totalPrice,
      'originalPrice': originalPrice,
      'city': city,
      'district': district,
      'neighborhood': neighborhood,
      'fullAddress': fullAddress,
      'location': GeoPoint(lat, lng),
      'items': items.map((e) => (e as BundleItemModel).toMap()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
      'isActive': isActive,
      'viewCount': viewCount,
    };
  }
}
