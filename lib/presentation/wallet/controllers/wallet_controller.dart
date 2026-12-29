import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../core/data/booking.dart';
import '../../../core/services/backend.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_widgets.dart';

class WalletTx {
  final String id;
  final String title;
  final double amount;
  final bool isCredit;
  final String method;
  final DateTime date;

  const WalletTx({
    required this.id,
    required this.title,
    required this.amount,
    required this.isCredit,
    required this.method,
    required this.date,
  });

  factory WalletTx.fromFirestore(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final amount = d['amount'], created = d['createdAt'];
    return WalletTx(
      id: doc.id,
      title: (d['description'] ?? 'Transaction').toString(),
      amount: amount is num ? amount.toDouble() : 0,
      // 'topup' was written by earlier versions of the app.
      isCredit: d['type'] == 'credit' || d['type'] == 'topup',
      method: (d['method'] ?? 'Wallet').toString(),
      // Still empty for a moment while the server fills in its timestamp.
      date: created is Timestamp ? created.toDate() : DateTime.now(),
    );
  }
}

class PromoOffer {
  final String code;
  final double amount;
  final String description;

  const PromoOffer(this.code, this.amount, this.description);
}

/// Wallet balance and history. The balance always comes from Firestore; local
/// code never adds to it by hand, so it cannot be counted twice.
class WalletController extends GetxController {
  static const List<PromoOffer> offers = [
    PromoOffer('WELCOME10', 1000, 'Welcome credit for new riders'),
    PromoOffer('RIDE50', 1500, 'Credit for your next rides'),
    PromoOffer('CYBER20', 2000, 'Limited time wallet credit'),
  ];

  final balance = 0.0.obs;
  final transactions = <WalletTx>[].obs;
  final isLoading = false.obs;
  final showUsd = false.obs;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _walletSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _txSub;

  @override
  void onInit() {
    super.onInit();
    _authSub = Backend.auth.authStateChanges().listen((user) {
      _walletSub?.cancel();
      _txSub?.cancel();
      balance.value = 0;
      transactions.clear();
      if (user != null) _listen(user.uid);
    });
  }

  void _listen(String uid) {
    _walletSub = _wallet(uid).snapshots().listen((doc) {
      final value = doc.data()?['balance'];
      balance.value = value is num ? value.toDouble() : 0;
    }, onError: (Object e) => debugPrint('Wallet stream: $e'));

    _txSub = Backend.db
        .collection('transactions')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .listen((snapshot) {
      transactions.assignAll(snapshot.docs.map(WalletTx.fromFirestore).toList()
        ..sort((a, b) => b.date.compareTo(a.date)));
    }, onError: (Object e) => debugPrint('Transactions stream: $e'));
  }

  DocumentReference<Map<String, dynamic>> _wallet(String uid) =>
      Backend.db.collection('wallets').doc(uid);

  String money(num amount) => Money.format(amount, inUsd: showUsd.value);

  /// Money spent per weekday (1 = Monday) in the current week only.
  Map<int, double> get weekSpending => spendingForWeek(DateTime.now());
  double get spentThisWeek => weekSpending.values.fold(0, (a, b) => a + b);

  @visibleForTesting
  Map<int, double> spendingForWeek(DateTime now) {
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    final nextMonday = DateTime(monday.year, monday.month, monday.day + 7);
    final days = {for (var d = 1; d <= 7; d++) d: 0.0};
    for (final tx in transactions) {
      if (tx.isCredit ||
          tx.date.isBefore(monday) ||
          !tx.date.isBefore(nextMonday)) {
        continue;
      }
      days[tx.date.weekday] = days[tx.date.weekday]! + tx.amount;
    }
    return days;
  }

  bool isRedeemed(String code) =>
      transactions.any((t) => t.id == _promoTxId(code)) ||
      // Codes redeemed with earlier versions of the app.
      transactions.any((t) => t.title == 'Promo Code Bonus: $code');

  String _promoTxId(String code) => 'promo_${Backend.uid}_$code';

  Future<bool> topUp(double amount, String method) => _move(
        amount: amount,
        credit: true,
        description: 'Top-up via $method',
        method: method,
        success: '${Money.pkr(amount)} added to your wallet.',
      );

  /// Pays a ride. The balance, the history and whatever [also] writes change in
  /// one step, and a ride that is already completed is never charged again.
  Future<bool> payForRide(double amount, String description, String bookingId,
      {void Function(Transaction t)? also}) async {
    final uid = Backend.uid;
    if (uid == null || amount <= 0 || isLoading.value) return false;
    isLoading.value = true;
    try {
      final enough = await Backend.db.runTransaction((t) async {
        final ride =
            await t.get(Backend.db.collection('bookings').doc(bookingId));
        if (ride.data()?['status'] == BookingStatus.completed.wire) return true;
        final have = (await t.get(_wallet(uid))).data()?['balance'];
        if (have is! num || have < amount) return false;
        t.set(
            _wallet(uid),
            {
              'userId': uid,
              'balance': have - amount,
              'currency': 'PKR',
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true));
        t.set(Backend.db.collection('transactions').doc('ride_$bookingId'), {
          'userId': uid,
          'amount': amount,
          'currency': 'PKR',
          'type': 'debit',
          'description': description,
          'method': 'RideEase Wallet',
          'status': 'completed',
          'bookingId': bookingId,
          'createdAt': FieldValue.serverTimestamp(),
        });
        also?.call(t);
        return true;
      }).timeout(const Duration(seconds: 12));
      if (!enough) {
        toast('Not enough balance',
            'Your wallet has ${Money.pkr(balance.value)}. Top up or choose cash.',
            error: true);
      }
      return enough;
    } catch (e) {
      debugPrint('Ride payment failed: $e');
      toast('Not paid', whyItFailed(e), error: true);
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Puts a ride the rider paid from their wallet into the captain's wallet.
  /// Marking the booking in the same step means it can only happen once.
  Future<void> receiveRide(String captain, String bookingId) async {
    try {
      final amount = await Backend.db.runTransaction((t) async {
        final ref = Backend.db.collection('bookings').doc(bookingId);
        final b = Booking.fromFirestore(await t.get(ref));
        final paid = b?.totalPaid;
        if (b == null || !b.owedToCaptain || paid == null) return null;
        final have = (await t.get(_wallet(captain))).data()?['balance'];
        t.update(ref, {'creditedAt': FieldValue.serverTimestamp()});
        t.set(
            _wallet(captain),
            {
              'userId': captain,
              'balance': (have is num ? have : 0) + paid,
              'currency': 'PKR',
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true));
        t.set(Backend.db.collection('transactions').doc('earn_$bookingId'), {
          'userId': captain,
          'amount': paid,
          'currency': 'PKR',
          'type': 'credit',
          'description': 'Ride with ${b.riderName}',
          'method': 'Ride payment',
          'status': 'completed',
          'bookingId': bookingId,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return paid;
      }).timeout(const Duration(seconds: 12));
      if (amount != null) {
        toast('Payment received', '${Money.pkr(amount)} is in your wallet.');
      }
    } catch (e) {
      debugPrint('Ride payment not received yet: $e'); // retried later
    }
  }

  Future<bool> redeem(String input) async {
    final code = input.trim().toUpperCase();
    final offer = offers.firstWhereOrNull((o) => o.code == code);
    if (offer == null) {
      toast('Code not found', 'Check the code and try again.', error: true);
      return false;
    }
    if (isRedeemed(code)) {
      toast('Already used', '$code can only be redeemed once.', error: true);
      return false;
    }
    // A fixed document id means a second redemption would be an update, which
    // the security rules reject.
    return _move(
      amount: offer.amount,
      credit: true,
      description: 'Promo code $code',
      method: 'Promo code',
      txId: _promoTxId(code),
      success: '${Money.pkr(offer.amount)} added with $code.',
    );
  }

  /// Balance and history change together or not at all.
  Future<bool> _move({
    required double amount,
    required bool credit,
    required String description,
    required String method,
    String? txId,
    String? success,
  }) async {
    final uid = Backend.uid;
    if (uid == null || amount <= 0 || isLoading.value) return false;
    isLoading.value = true;
    try {
      final batch = Backend.db.batch();
      batch.set(
          _wallet(uid),
          {
            'userId': uid,
            'balance': FieldValue.increment(credit ? amount : -amount),
            'currency': 'PKR',
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true));
      batch.set(Backend.db.collection('transactions').doc(txId), {
        'userId': uid,
        'amount': amount,
        'currency': 'PKR',
        'type': credit ? 'credit' : 'debit',
        'description': description,
        'method': method,
        'status': 'completed',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await batch.commit().timeout(const Duration(seconds: 12));
      if (success != null) toast('Wallet updated', success);
      return true;
    } catch (e) {
      debugPrint('Wallet update failed: $e');
      toast('Wallet not updated',
          'We could not confirm this with the server. Check your balance before trying again.',
          error: true);
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    _authSub?.cancel();
    _walletSub?.cancel();
    _txSub?.cancel();
    super.onClose();
  }
}
