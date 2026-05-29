import 'package:cloud_firestore/cloud_firestore.dart';

class FavoritesRemoteDataSource {
  final FirebaseFirestore _firestore;

  FavoritesRemoteDataSource({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<void> toggleFavorite(String userId, String listingId) async {
    final query = await _firestore
        .collection('favorites')
        .where('userId', isEqualTo: userId)
        .where('listingId', isEqualTo: listingId)
        .get();

    if (query.docs.isEmpty) {
      await _firestore.collection('favorites').add({
        'userId': userId,
        'listingId': listingId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      for (var doc in query.docs) {
        await doc.reference.delete();
      }
    }
  }

  Stream<List<String>> getUserFavoritesStream(String userId) {
    return _firestore
        .collection('favorites')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => doc.data()['listingId'] as String).toList());
  }
}
