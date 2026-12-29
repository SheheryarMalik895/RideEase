import 'package:cloud_firestore/cloud_firestore.dart';

class PromoCodeModel {
  final String id;
  final String code;
  final String discount;
  final String description;
  final String validity;
  final double amount; // Actual discount amount
  final bool isActive;
  final DateTime? expiryDate;
  final List<String> usedBy; // Track which users have used it
  final int? maxUses; // Maximum times code can be used

  PromoCodeModel({
    required this.id,
    required this.code,
    required this.discount,
    required this.description,
    required this.validity,
    required this.amount,
    this.isActive = true,
    this.expiryDate,
    this.usedBy = const [],
    this.maxUses,
  });

  // Convert to JSON for Firestore
  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'discount': discount,
      'description': description,
      'validity': validity,
      'amount': amount,
      'isActive': isActive,
      'expiryDate': expiryDate != null ? Timestamp.fromDate(expiryDate!) : null,
      'usedBy': usedBy,
      'maxUses': maxUses,
    };
  }

  // Create from Firestore
  factory PromoCodeModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PromoCodeModel(
      id: doc.id,
      code: data['code'] ?? '',
      discount: data['discount'] ?? '',
      description: data['description'] ?? '',
      validity: data['validity'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      isActive: data['isActive'] ?? true,
      expiryDate: data['expiryDate'] != null
          ? (data['expiryDate'] as Timestamp).toDate()
          : null,
      usedBy: List<String>.from(data['usedBy'] ?? []),
      maxUses: data['maxUses'],
    );
  }

  // Check if promo code is valid
  bool isValid() {
    if (!isActive) return false;
    if (expiryDate != null && DateTime.now().isAfter(expiryDate!)) return false;
    if (maxUses != null && usedBy.length >= maxUses!) return false;
    return true;
  }

  // Check if user has already used this code
  bool hasUserUsed(String userId) {
    return usedBy.contains(userId);
  }
}
