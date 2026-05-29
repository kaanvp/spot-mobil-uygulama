// lib/features/sales/data/models/sale_transaction_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class SaleTransactionModel {
  final String id;
  final String listingId;
  final String sellerId;
  final String buyerId;
  final String initiatorId;
  final String status; // 'pending', 'confirmed', 'cancelled', 'expired'
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool sellerRated;
  final bool buyerRated;

  SaleTransactionModel({
    required this.id,
    required this.listingId,
    required this.sellerId,
    required this.buyerId,
    required this.initiatorId,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
    this.sellerRated = false,
    this.buyerRated = false,
  });

  factory SaleTransactionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SaleTransactionModel(
      id: doc.id,
      listingId: data['listingId'] ?? '',
      sellerId: data['sellerId'] ?? '',
      buyerId: data['buyerId'] ?? '',
      initiatorId: data['initiatorId'] ?? '',
      status: data['status'] ?? 'pending',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expiresAt: (data['expiresAt'] as Timestamp?)?.toDate() ?? DateTime.now().add(const Duration(hours: 72)),
      sellerRated: data['sellerRated'] ?? false,
      buyerRated: data['buyerRated'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'listingId': listingId,
      'sellerId': sellerId,
      'buyerId': buyerId,
      'initiatorId': initiatorId,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
      'sellerRated': sellerRated,
      'buyerRated': buyerRated,
    };
  }
}
