// lib/features/listings/domain/repositories/i_listing_repository.dart

import 'dart:io';
import '../entities/listing_entity.dart';

abstract interface class IListingRepository {
  /// Seçilen görselleri Firebase Storage'a yükler, indirme URL listesi döndürür.
  Future<List<String>> uploadImageFiles(List<File> images);

  /// Yeni ilan oluşturur (Firestore > listings).
  Future<void> createListing(ListingEntity listing);

  /// Şehir / kategori bazlı filtreli ilanları getirir.
  Future<List<ListingEntity>> filterListings({
    String? city,
    String? category,
  });

  /// Belirli bir konuma belirli km yarıçapı içindeki ilanları getirir.
  Future<List<ListingEntity>> getNearbyListings({
    required double lat,
    required double lng,
    double radiusKm = 10,
  });

  /// Belirli bir satıcının aktif ilanlarını getirir.
  Future<List<ListingEntity>> fetchUserActiveListings(String uid);

  /// Tekil ilan detayını id ile getirir.
  Future<ListingEntity?> getListingById(String id);

  /// Çoklu ilanları id listesi ile getirir.
  Future<List<ListingEntity>> getListingsByIds(List<String> ids);

  /// İlanı pasif yapar (soft delete).
  Future<void> deactivateListing(String listingId);

  /// İlanı satıldı olarak işaretler.
  Future<void> markAsSold(String listingId);
}
