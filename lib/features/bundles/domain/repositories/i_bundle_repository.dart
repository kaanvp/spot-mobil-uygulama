// lib/features/bundles/domain/repositories/i_bundle_repository.dart

import 'dart:io';
import '../entities/bundle_entity.dart';

abstract interface class IBundleRepository {
  /// Yeni bundle oluşturur (Firestore > bundles).
  Future<void> createBundle(BundleEntity bundle, List<List<File>> itemImageFiles);

  /// Konuma yakın bundle'ları getirir.
  Future<List<BundleEntity>> getNearbyBundles({
    required double lat,
    required double lng,
    double radiusKm = 10,
  });

  /// Şehir / kategori bazlı filtreleme.
  Future<List<BundleEntity>> filterBundles({
    String? city,
  });

  /// Tekil bundle detayı.
  Future<BundleEntity?> getBundleById(String id);

  /// Bundle'ı pasif yapar.
  Future<void> deactivateBundle(String bundleId);

  /// Paket içindeki bir ürünü satıldı olarak işaretler.
  Future<void> markBundleItemSold(String bundleId, String itemId);

  /// Kullanıcının bundle'larını getirir.
  Future<List<BundleEntity>> fetchUserBundles(String uid);
}
