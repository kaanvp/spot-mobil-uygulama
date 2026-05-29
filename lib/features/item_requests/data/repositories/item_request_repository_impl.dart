// lib/features/item_requests/data/repositories/item_request_repository_impl.dart

import '../../domain/entities/item_request_entity.dart';
import '../../domain/repositories/i_item_request_repository.dart';
import '../data_sources/item_request_remote_data_source.dart';
import '../models/item_request_model.dart';

class ItemRequestRepositoryImpl implements IItemRequestRepository {
  final ItemRequestRemoteDataSource _dataSource;

  const ItemRequestRepositoryImpl(this._dataSource);

  @override
  Future<void> createRequest(ItemRequestEntity request) {
    final model = ItemRequestModel(
      id: request.id,
      requesterId: request.requesterId,
      requesterName: request.requesterName,
      requesterPhotoUrl: request.requesterPhotoUrl,
      title: request.title,
      description: request.description,
      category: request.category,
      maxBudget: request.maxBudget,
      city: request.city,
      district: request.district,
      neighborhood: request.neighborhood,
      lat: request.lat,
      lng: request.lng,
      radiusKm: request.radiusKm,
      createdAt: request.createdAt,
      expiresAt: request.expiresAt,
      isActive: request.isActive,
      responseCount: request.responseCount,
    );
    return _dataSource.createRequest(model);
  }

  @override
  Future<List<ItemRequestEntity>> filterRequests({String? city, String? category}) =>
      _dataSource.filterRequests(city: city, category: category);

  @override
  Future<List<ItemRequestEntity>> getNearbyRequests({
    required double lat,
    required double lng,
    double radiusKm = 10,
  }) => _dataSource.getNearbyRequests(lat: lat, lng: lng, radiusKm: radiusKm);

  @override
  Future<ItemRequestEntity?> getRequestById(String id) =>
      _dataSource.getRequestById(id);

  @override
  Future<void> deactivateRequest(String requestId) =>
      _dataSource.deactivateRequest(requestId);

  @override
  Future<void> respondToRequest(String requestId, String sellerId, String listingId) =>
      _dataSource.respondToRequest(requestId, sellerId, listingId);

  @override
  Future<List<ItemRequestEntity>> fetchUserRequests(String uid) =>
      _dataSource.fetchUserRequests(uid);
}
