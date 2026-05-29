// lib/features/listings/data/repositories/listing_repository_impl.dart

import 'dart:io';
import '../../domain/entities/listing_entity.dart';
import '../../domain/repositories/i_listing_repository.dart';
import '../data_sources/listing_remote_data_source.dart';
import '../models/listing_model.dart';

class ListingRepositoryImpl implements IListingRepository {
  final ListingRemoteDataSource _dataSource;

  const ListingRepositoryImpl(this._dataSource);

  @override
  Future<List<String>> uploadImageFiles(List<File> images) =>
      _dataSource.uploadImageFiles(images);

  @override
  Future<void> createListing(ListingEntity listing) {
    final model = ListingModel(
      id: listing.id,
      sellerId: listing.sellerId,
      sellerName: listing.sellerName,
      sellerPhone: listing.sellerPhone,
      title: listing.title,
      description: listing.description,
      price: listing.price,
      category: listing.category,
      city: listing.city,
      district: listing.district,
      neighborhood: listing.neighborhood,
      street: listing.street,
      fullAddress: listing.fullAddress,
      lat: listing.lat,
      lng: listing.lng,
      imageUrls: listing.imageUrls,
      createdAt: listing.createdAt,
      isActive: listing.isActive,
    );
    return _dataSource.createListing(model);
  }

  @override
  Future<List<ListingEntity>> filterListings({
    String? city,
    String? category,
  }) =>
      _dataSource.filterListings(city: city, category: category);

  @override
  Future<List<ListingEntity>> getNearbyListings({
    required double lat,
    required double lng,
    double radiusKm = 10,
  }) =>
      _dataSource.getNearbyListings(lat: lat, lng: lng, radiusKm: radiusKm);

  @override
  Future<List<ListingEntity>> fetchUserActiveListings(String uid) =>
      _dataSource.fetchUserActiveListings(uid);

  @override
  Future<ListingEntity?> getListingById(String id) =>
      _dataSource.getListingById(id);

  @override
  Future<List<ListingEntity>> getListingsByIds(List<String> ids) =>
      _dataSource.getListingsByIds(ids);

  @override
  Future<void> deactivateListing(String listingId) =>
      _dataSource.deactivateListing(listingId);

  @override
  Future<void> markAsSold(String listingId) =>
      _dataSource.markAsSold(listingId);
}
