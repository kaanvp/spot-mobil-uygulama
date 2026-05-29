// lib/features/item_requests/domain/repositories/i_item_request_repository.dart

import '../entities/item_request_entity.dart';

abstract interface class IItemRequestRepository {
  Future<void> createRequest(ItemRequestEntity request);
  
  Future<List<ItemRequestEntity>> getNearbyRequests({
    required double lat,
    required double lng,
    double radiusKm = 10,
  });
  
  Future<List<ItemRequestEntity>> filterRequests({
    String? city,
    String? category,
  });
  
  Future<ItemRequestEntity?> getRequestById(String id);
  
  Future<void> deactivateRequest(String requestId);
  
  Future<void> respondToRequest(String requestId, String sellerId, String listingId);
  
  Future<List<ItemRequestEntity>> fetchUserRequests(String uid);
}
