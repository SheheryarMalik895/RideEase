import 'package:flutter/foundation.dart';
import '../models/services/firestore_service.dart';
import '../models/wallet_model.dart';
import '../models/promo_model.dart';

class WalletViewModel extends ChangeNotifier {
  final FirestoreService _firestoreService;

  WalletViewModel(this._firestoreService);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  WalletModel? _wallet;
  WalletModel? get wallet => _wallet;

  List<TransactionModel> _transactions = [];
  List<TransactionModel> get transactions => _transactions;

  List<PromoModel> _availablePromos = [];
  List<PromoModel> get availablePromos => _availablePromos;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  double get balance => _wallet?.balance ?? 0.0;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  Future<void> loadWallet(String userId) async {
    _setLoading(true);
    _setError(null);
    try {
      _wallet = await _firestoreService.getWallet(userId);
      if (_wallet != null) {
        _transactions = _wallet!.transactions;
      }
      _setLoading(false);
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
    }
  }

  Future<bool> addMoney(String userId, double amount) async {
    if (amount <= 0) {
      _setError('Amount must be greater than 0');
      return false;
    }

    _setLoading(true);
    _setError(null);
    try {
      final newBalance = balance + amount;
      await _firestoreService.updateWalletBalance(userId, newBalance);

      final transaction = TransactionModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        amount: amount,
        type: 'credit',
        timestamp: DateTime.now(),
        description: 'Money added to wallet',
      );

      await _firestoreService.addTransaction(userId, transaction);
      await loadWallet(userId);
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  Future<bool> deductMoney(
      String userId, double amount, String description) async {
    if (amount <= 0) {
      _setError('Amount must be greater than 0');
      return false;
    }

    if (amount > balance) {
      _setError('Insufficient balance');
      return false;
    }

    _setLoading(true);
    _setError(null);
    try {
      final newBalance = balance - amount;
      await _firestoreService.updateWalletBalance(userId, newBalance);

      final transaction = TransactionModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        amount: amount,
        type: 'debit',
        timestamp: DateTime.now(),
        description: description,
      );

      await _firestoreService.addTransaction(userId, transaction);
      await loadWallet(userId);
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  Future<void> loadPromos() async {
    _setLoading(true);
    _setError(null);
    try {
      _availablePromos = await _firestoreService.getActivePromos();
      _setLoading(false);
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
    }
  }

  Future<PromoModel?> validatePromoCode(String code) async {
    _setLoading(true);
    _setError(null);
    try {
      final promo = await _firestoreService.validatePromo(code);
      _setLoading(false);
      if (promo == null) {
        _setError('Invalid or expired promo code');
      }
      return promo;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return null;
    }
  }
}
