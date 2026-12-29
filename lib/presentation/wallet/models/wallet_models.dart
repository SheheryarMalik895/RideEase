import 'package:cloud_firestore/cloud_firestore.dart';

/// Wallet Model representing user's wallet data in Firestore
class WalletModel {
  final String userId;
  final double balance;
  final DateTime createdAt;
  final DateTime updatedAt;

  WalletModel({
    required this.userId,
    required this.balance,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'balance': balance,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  factory WalletModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return WalletModel(
      userId: data['userId'] ?? '',
      balance: (data['balance'] ?? 0.0).toDouble(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

/// Transaction Model representing wallet transactions in Firestore
class TransactionModel {
  final String id;
  final String userId;
  final double amount;
  final String type; // 'credit' or 'debit'
  final String description;
  final String? method;
  final String status; // 'completed', 'pending', 'failed'
  final DateTime createdAt;

  TransactionModel({
    required this.id,
    required this.userId,
    required this.amount,
    required this.type,
    required this.description,
    this.method,
    required this.status,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'amount': amount,
        'type': type,
        'description': description,
        'method': method,
        'status': status,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory TransactionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TransactionModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      amount: (data['amount'] ?? 0.0).toDouble(),
      type: data['type'] ?? 'debit',
      description: data['description'] ?? '',
      method: data['method'],
      status: data['status'] ?? 'completed',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  // Convert to Map for displaying in UI
  Map<String, dynamic> toDisplayMap() => {
        'id': id,
        'type': type == 'credit' ? 'Credit' : 'Debit',
        'amount': amount,
        'description': description,
        'method': method,
        'status': status,
        'date': createdAt.toIso8601String(),
      };
}

/// Card Model for Firestore (already exists in CardController but defining here for consistency)
class CardModelFirestore {
  final String id;
  final String userId;
  final String number;
  final String holder;
  final String expiry;
  final String type;
  final bool isPrimary;
  final DateTime createdAt;

  CardModelFirestore({
    required this.id,
    required this.userId,
    required this.number,
    required this.holder,
    required this.expiry,
    required this.type,
    required this.isPrimary,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'number': number,
        'holder': holder,
        'expiry': expiry,
        'type': type,
        'isPrimary': isPrimary,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory CardModelFirestore.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CardModelFirestore(
      id: doc.id,
      userId: data['userId'] ?? '',
      number: data['number'] ?? '',
      holder: data['holder'] ?? '',
      expiry: data['expiry'] ?? '',
      type: data['type'] ?? 'Visa',
      isPrimary: data['isPrimary'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
