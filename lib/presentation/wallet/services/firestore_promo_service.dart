import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/promo_code_model.dart';

class FirestorePromoService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final CollectionReference _promoCodesCollection =
      FirebaseFirestore.instance.collection('promoCodes');

  /// Get all active promo codes
  Future<List<PromoCodeModel>> getPromoCodes() async {
    try {
      final snapshot =
          await _promoCodesCollection.where('isActive', isEqualTo: true).get();

      return snapshot.docs
          .map((doc) => PromoCodeModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get promo codes: $e');
    }
  }

  /// Stream promo codes for real-time updates
  Stream<List<PromoCodeModel>> streamPromoCodes() {
    return _promoCodesCollection
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => PromoCodeModel.fromFirestore(doc))
            .toList());
  }

  /// Apply promo code
  Future<PromoCodeModel?> applyPromoCode(String code, String userId) async {
    try {
      final snapshot = await _promoCodesCollection
          .where('code', isEqualTo: code.toUpperCase())
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        throw Exception('Invalid promo code');
      }

      final promoDoc = snapshot.docs.first;
      final promo = PromoCodeModel.fromFirestore(promoDoc);

      // Validate promo code
      if (!promo.isValid()) {
        throw Exception('Promo code has expired or reached maximum uses');
      }

      if (promo.hasUserUsed(userId)) {
        throw Exception('You have already used this promo code');
      }

      // Add user to usedBy list
      await promoDoc.reference.update({
        'usedBy': FieldValue.arrayUnion([userId])
      });

      return promo;
    } catch (e) {
      rethrow;
    }
  }

  /// Check if user has used a promo code
  Future<bool> hasUserUsedPromo(String code, String userId) async {
    try {
      final snapshot = await _promoCodesCollection
          .where('code', isEqualTo: code.toUpperCase())
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return false;

      final promo = PromoCodeModel.fromFirestore(snapshot.docs.first);
      return promo.hasUserUsed(userId);
    } catch (e) {
      return false;
    }
  }

  /// Get user's applied promo codes
  Future<List<PromoCodeModel>> getUserAppliedPromos(String userId) async {
    try {
      final snapshot = await _promoCodesCollection
          .where('usedBy', arrayContains: userId)
          .get();

      return snapshot.docs
          .map((doc) => PromoCodeModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get applied promos: $e');
    }
  }
}
