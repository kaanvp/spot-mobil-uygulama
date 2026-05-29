// lib/features/bundles/data/repositories/bundle_repository_impl.dart

import 'dart:io';
import 'package:uuid/uuid.dart';
import '../../domain/entities/bundle_entity.dart';
import '../../domain/repositories/i_bundle_repository.dart';
import '../data_sources/bundle_remote_data_source.dart';
import '../models/bundle_model.dart';

class BundleRepositoryImpl implements IBundleRepository {
  final BundleRemoteDataSource _dataSource;
  final Uuid _uuid = const Uuid();

  const BundleRepositoryImpl(this._dataSource);

  @override
  Future<void> createBundle(BundleEntity bundle, List<List<File>> itemImageFiles) async {
    // Önce her ürünün resimlerini yükleyelim ve BundleItemModel'leri oluşturalım
    final List<BundleItemModel> finalItems = [];

    for (int i = 0; i < bundle.items.length; i++) {
      final item = bundle.items[i];
      final files = itemImageFiles[i];
      
      List<String> uploadedUrls = [];
      if (files.isNotEmpty) {
        uploadedUrls = await _dataSource.uploadImageFiles(files);
      }

      finalItems.add(
        BundleItemModel(
          id: _uuid.v4(),
          title: item.title,
          category: item.category,
          price: item.price,
          description: item.description,
          imageUrls: uploadedUrls,
          isSold: false,
        )
      );
    }

    final model = BundleModel(
      id: bundle.id, // Firestore'da oluşacak, burada boş bırakabiliriz
      sellerId: bundle.sellerId,
      sellerName: bundle.sellerName,
      sellerPhone: bundle.sellerPhone,
      sellerPhotoUrl: bundle.sellerPhotoUrl,
      title: bundle.title,
      description: bundle.description,
      totalPrice: bundle.totalPrice,
      originalPrice: bundle.originalPrice,
      city: bundle.city,
      district: bundle.district,
      neighborhood: bundle.neighborhood,
      fullAddress: bundle.fullAddress,
      lat: bundle.lat,
      lng: bundle.lng,
      items: finalItems,
      createdAt: bundle.createdAt,
      expiresAt: bundle.expiresAt,
      isActive: bundle.isActive,
      viewCount: bundle.viewCount,
    );

    return _dataSource.createBundle(model);
  }

  @override
  Future<List<BundleEntity>> filterBundles({String? city}) =>
      _dataSource.filterBundles(city: city);

  @override
  Future<List<BundleEntity>> getNearbyBundles({
    required double lat,
    required double lng,
    double radiusKm = 10,
  }) => _dataSource.getNearbyBundles(lat: lat, lng: lng, radiusKm: radiusKm);

  @override
  Future<List<BundleEntity>> fetchUserBundles(String uid) =>
      _dataSource.fetchUserBundles(uid);

  @override
  Future<BundleEntity?> getBundleById(String id) =>
      _dataSource.getBundleById(id);

  @override
  Future<void> deactivateBundle(String bundleId) =>
      _dataSource.deactivateBundle(bundleId);

  @override
  Future<void> markBundleItemSold(String bundleId, String itemId) =>
      _dataSource.markBundleItemSold(bundleId, itemId);
}
