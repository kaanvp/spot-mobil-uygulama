// lib/features/sales/presentation/providers/sales_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/data_sources/sales_remote_data_source.dart';
import '../../data/models/sale_transaction_model.dart';

final salesRemoteDataSourceProvider = Provider<SalesRemoteDataSource>((ref) {
  return SalesRemoteDataSource();
});

final initiateSaleProvider = FutureProvider.family<void, Map<String, dynamic>>((ref, params) async {
  final dataSource = ref.read(salesRemoteDataSourceProvider);
  return dataSource.initiateSale(
    listingId: params['listingId'],
    sellerId: params['sellerId'],
    buyerId: params['buyerId'],
    initiatorId: params['initiatorId'],
  );
});

final confirmSaleProvider = FutureProvider.family<void, Map<String, dynamic>>((ref, params) async {
  final dataSource = ref.read(salesRemoteDataSourceProvider);
  return dataSource.confirmSale(params['transactionId'], params['currentUserId']);
});

final rejectSaleProvider = FutureProvider.family<void, Map<String, dynamic>>((ref, params) async {
  final dataSource = ref.read(salesRemoteDataSourceProvider);
  return dataSource.rejectSale(params['transactionId'], params['currentUserId']);
});

final rateTransactionProvider = FutureProvider.family<void, Map<String, dynamic>>((ref, params) async {
  final dataSource = ref.read(salesRemoteDataSourceProvider);
  return dataSource.rateTransaction(
    transactionId: params['transactionId'],
    reviewerId: params['reviewerId'],
    rating: params['rating'],
    comment: params['comment'],
  );
});

final watchTransactionProvider = StreamProvider.family<SaleTransactionModel?, ({String listingId, String currentUserId, String otherUserId})>((ref, params) {
  final firestore = FirebaseFirestore.instance;
  final currentUserId = params.currentUserId;
  final otherUserId = params.otherUserId;
  final listingId = params.listingId;

  return firestore
      .collection('sales')
      .where('listingId', isEqualTo: listingId)
      .snapshots()
      .map((snapshot) {
        try {
          final docs = snapshot.docs.where((doc) {
            final data = doc.data();
            final sellerId = data['sellerId'] as String?;
            final buyerId = data['buyerId'] as String?;
            return (sellerId == currentUserId && buyerId == otherUserId) ||
                   (sellerId == otherUserId && buyerId == currentUserId);
          }).toList();

          if (docs.isEmpty) return null;
          
          // En güncel olanı al
          docs.sort((a, b) => (b.data()['createdAt'] as Timestamp).compareTo(a.data()['createdAt'] as Timestamp));
          return SaleTransactionModel.fromFirestore(docs.first);
        } catch (e) {
          return null;
        }
      });
});
