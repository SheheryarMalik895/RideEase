import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/promo_code_model.dart';
import '../services/firestore_promo_service.dart';
import 'wallet_controller.dart';

class PromoCodeController extends GetxController {
  final FirestorePromoService _promoService = FirestorePromoService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final promoCodes = <PromoCodeModel>[].obs;
  final appliedPromo = Rx<PromoCodeModel?>(null);
  final isLoading = false.obs;
  final appliedPromoCodes = <String>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadPromoCodes();
    loadAppliedPromos();
  }

  /// Load all promo codes from Firestore
  void loadPromoCodes() async {
    try {
      isLoading(true);
      final codes = await _promoService.getPromoCodes();
      promoCodes.value = codes;
    } catch (e) {
      Get.snackbar(
        'Error',
        e.toString(),
        backgroundColor: const Color(0xFFFF0000),
        colorText: const Color(0xFFFFFFFF),
      );
    } finally {
      isLoading(false);
    }
  }

  /// Load user's applied promo codes
  void loadAppliedPromos() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final applied = await _promoService.getUserAppliedPromos(userId);
      appliedPromoCodes.value = applied.map((p) => p.code).toList();
    } catch (e) {
      print('Error loading applied promos: $e');
    }
  }

  /// Apply promo code
  Future<void> applyPromoCode(String code) async {
    if (code.isEmpty) {
      Get.snackbar(
        'Error',
        'Please enter a promo code',
        backgroundColor: const Color(0xFFFF0000),
        colorText: const Color(0xFFFFFFFF),
      );
      return;
    }

    try {
      isLoading(true);
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not logged in');
      }

      final promo =
          await _promoService.applyPromoCode(code.toUpperCase(), userId);

      if (promo != null) {
        appliedPromo.value = promo;
        appliedPromoCodes.add(promo.code);

        // Add money to wallet
        final walletController = Get.find<WalletController>();
        walletController.balance.value += promo.amount;

        // Create transaction in Firestore
        await walletController.firestoreService.addTransaction(
          userId: userId,
          amount: promo.amount,
          type: 'credit',
          description: 'Promo code: ${promo.code}',
          method: 'Promo Code',
          status: 'completed',
        );

        Get.snackbar(
          'Success',
          'Promo code applied! \$${promo.amount} added to your wallet',
          backgroundColor: const Color(0xFFAFFF00),
          colorText: const Color(0xFF000000),
        );

        // Refresh wallet data
        walletController.loadWalletData();
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        e.toString().replaceAll('Exception: ', ''),
        backgroundColor: const Color(0xFFFF0000),
        colorText: const Color(0xFFFFFFFF),
      );
    } finally {
      isLoading(false);
    }
  }

  /// Check if user has used a promo code
  bool hasUserApplied(String code) {
    return appliedPromoCodes.contains(code);
  }

  /// Quick apply from available offers
  Future<void> quickApply(PromoCodeModel promo) async {
    await applyPromoCode(promo.code);
  }
}
