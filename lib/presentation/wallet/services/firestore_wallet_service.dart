import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/wallet_models.dart';

/// Firestore Service for Wallet Operations
/// Handles all database operations for wallet, transactions, and cards
class FirestoreWalletService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection references
  CollectionReference get _walletsCollection =>
      _firestore.collection('wallets');
  CollectionReference get _transactionsCollection =>
      _firestore.collection('transactions');
  CollectionReference get _cardsCollection => _firestore.collection('cards');

  // ==================== WALLET OPERATIONS ====================

  /// Get or create wallet for user
  Future<WalletModel> getOrCreateWallet(String userId) async {
    try {
      final doc = await _walletsCollection.doc(userId).get();

      if (doc.exists) {
        return WalletModel.fromFirestore(doc);
      } else {
        // Create new wallet with zero balance
        final newWallet = WalletModel(
          userId: userId,
          balance: 0.0,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        await _walletsCollection.doc(userId).set(newWallet.toJson());
        return newWallet;
      }
    } catch (e) {
      throw Exception('Failed to get wallet: $e');
    }
  }

  /// Update wallet balance
  Future<void> updateWalletBalance(String userId, double newBalance) async {
    try {
      await _walletsCollection.doc(userId).update({
        'balance': newBalance,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update wallet balance: $e');
    }
  }

  /// Stream wallet balance for real-time updates
  Stream<WalletModel> streamWallet(String userId) {
    return _walletsCollection
        .doc(userId)
        .snapshots()
        .map((doc) => WalletModel.fromFirestore(doc));
  }

  // ==================== TRANSACTION OPERATIONS ====================

  /// Add a new transaction
  Future<TransactionModel> addTransaction({
    required String userId,
    required double amount,
    required String type,
    required String description,
    String? method,
    String status = 'completed',
  }) async {
    try {
      final docRef = _transactionsCollection.doc();
      final transaction = TransactionModel(
        id: docRef.id,
        userId: userId,
        amount: amount,
        type: type,
        description: description,
        method: method,
        status: status,
        createdAt: DateTime.now(),
      );

      await docRef.set(transaction.toJson());
      return transaction;
    } catch (e) {
      throw Exception('Failed to add transaction: $e');
    }
  }

  /// Get all transactions for a user
  Future<List<TransactionModel>> getUserTransactions(String userId) async {
    try {
      final snapshot = await _transactionsCollection
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      return snapshot.docs
          .map((doc) => TransactionModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get transactions: $e');
    }
  }

  /// Stream transactions for real-time updates
  Stream<List<TransactionModel>> streamUserTransactions(String userId) {
    return _transactionsCollection
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TransactionModel.fromFirestore(doc))
            .toList());
  }

  // ==================== CARD OPERATIONS ====================

  /// Add a new card
  Future<CardModelFirestore> addCard({
    required String userId,
    required String number,
    required String holder,
    required String expiry,
    required String type,
    required bool isPrimary,
  }) async {
    try {
      final docRef = _cardsCollection.doc();
      final card = CardModelFirestore(
        id: docRef.id,
        userId: userId,
        number: number,
        holder: holder,
        expiry: expiry,
        type: type,
        isPrimary: isPrimary,
        createdAt: DateTime.now(),
      );

      await docRef.set(card.toJson());
      return card;
    } catch (e) {
      throw Exception('Failed to add card: $e');
    }
  }

  /// Get all cards for a user
  Future<List<CardModelFirestore>> getUserCards(String userId) async {
    try {
      final snapshot = await _cardsCollection
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: false)
          .get();

      return snapshot.docs
          .map((doc) => CardModelFirestore.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get cards: $e');
    }
  }

  /// Update card (e.g., set as primary)
  Future<void> updateCard(String cardId, Map<String, dynamic> data) async {
    try {
      await _cardsCollection.doc(cardId).update(data);
    } catch (e) {
      throw Exception('Failed to update card: $e');
    }
  }

  /// Delete a card
  Future<void> deleteCard(String cardId) async {
    try {
      await _cardsCollection.doc(cardId).delete();
    } catch (e) {
      throw Exception('Failed to delete card: $e');
    }
  }

  /// Set a card as primary (and unset others)
  Future<void> setPrimaryCard(String userId, String cardId) async {
    try {
      final batch = _firestore.batch();

      // Get all user cards
      final snapshot =
          await _cardsCollection.where('userId', isEqualTo: userId).get();

      // Update all cards
      for (var doc in snapshot.docs) {
        batch.update(doc.reference, {'isPrimary': doc.id == cardId});
      }

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to set primary card: $e');
    }
  }

  /// Stream user cards for real-time updates
  Stream<List<CardModelFirestore>> streamUserCards(String userId) {
    return _cardsCollection
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CardModelFirestore.fromFirestore(doc))
            .toList());
  }

  // ==================== COMBINED OPERATIONS ====================

  /// Add money to wallet (creates transaction and updates balance)
  Future<void> addMoneyToWallet({
    required String userId,
    required double amount,
    required String method,
  }) async {
    try {
      // Get current wallet
      final wallet = await getOrCreateWallet(userId);

      // Calculate new balance
      final newBalance = wallet.balance + amount;

      // Update balance
      await updateWalletBalance(userId, newBalance);

      // Add transaction record
      await addTransaction(
        userId: userId,
        amount: amount,
        type: 'credit',
        description: 'Money Added via $method',
        method: method,
        status: 'completed',
      );
    } catch (e) {
      throw Exception('Failed to add money: $e');
    }
  }
}
