import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../core/services/backend.dart';
import '../../../core/widgets/app_widgets.dart';

/// Only the last four digits ever leave the form.
class CardModel {
  final String id;
  final String number;
  final String holder;
  final String expiry;
  final String type;
  final bool isPrimary;
  final DateTime createdAt;

  const CardModel({
    required this.id,
    required this.number,
    required this.holder,
    required this.expiry,
    required this.type,
    required this.isPrimary,
    required this.createdAt,
  });

  factory CardModel.fromFirestore(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final created = d['createdAt'];
    return CardModel(
      id: doc.id,
      number: (d['number'] ?? '').toString(),
      holder: (d['holder'] ?? '').toString(),
      expiry: (d['expiry'] ?? '').toString(),
      type: (d['type'] ?? 'Card').toString(),
      isPrimary: d['isPrimary'] == true,
      createdAt: created is Timestamp ? created.toDate() : DateTime.now(),
    );
  }

  String get lastFour =>
      number.length <= 4 ? number : number.substring(number.length - 4);
}

class CardController extends GetxController {
  final cards = <CardModel>[].obs;
  final isLoading = false.obs;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _cardsSub;

  CollectionReference<Map<String, dynamic>> get _collection =>
      Backend.db.collection('cards');

  CardModel? get primary =>
      cards.firstWhereOrNull((c) => c.isPrimary) ?? cards.firstOrNull;

  @override
  void onInit() {
    super.onInit();
    _authSub = Backend.auth.authStateChanges().listen((user) {
      _cardsSub?.cancel();
      cards.clear();
      if (user == null) return;
      // Sorted here instead of with orderBy, which would need a composite
      // index that the project does not have.
      _cardsSub = _collection
          .where('userId', isEqualTo: user.uid)
          .snapshots()
          .listen((snapshot) {
        cards.assignAll(snapshot.docs.map(CardModel.fromFirestore).toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt)));
      }, onError: (Object e) => debugPrint('Cards stream: $e'));
    });
  }

  Future<bool> addCard(
      {required String number,
      required String holder,
      required String expiry}) async {
    final uid = Backend.uid;
    if (uid == null) return false;
    final digits = number.replaceAll(RegExp(r'\D'), '');
    return _run('Card not added', () async {
      await _collection.add({
        'userId': uid,
        'number': '**** **** **** ${digits.substring(digits.length - 4)}',
        'holder': holder.trim(),
        'expiry': expiry.trim(),
        'type': brandOf(digits),
        'isPrimary': cards.isEmpty,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<bool> deleteCard(CardModel card) => _run('Card not removed', () async {
        final batch = Backend.db.batch()..delete(_collection.doc(card.id));
        // Keep one primary card as long as there are cards left.
        final next = cards.firstWhereOrNull((c) => c.id != card.id);
        if (card.isPrimary && next != null) {
          batch.update(_collection.doc(next.id), {'isPrimary': true});
        }
        await batch.commit();
      });

  Future<bool> setPrimary(CardModel card) => _run('Card not updated', () async {
        final batch = Backend.db.batch();
        for (final c in cards) {
          batch.update(_collection.doc(c.id), {'isPrimary': c.id == card.id});
        }
        await batch.commit();
      });

  Future<bool> _run(String failTitle, Future<void> Function() action) async {
    if (isLoading.value) return false;
    isLoading.value = true;
    try {
      await action().timeout(const Duration(seconds: 12));
      return true;
    } catch (e) {
      debugPrint('$failTitle: $e');
      toast(failTitle, 'Check your connection and try again.', error: true);
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  static String brandOf(String digits) {
    if (digits.startsWith('4')) return 'Visa';
    if (RegExp(r'^(5[1-5]|2[2-7])').hasMatch(digits)) return 'Mastercard';
    if (RegExp(r'^3[47]').hasMatch(digits)) return 'Amex';
    if (digits.startsWith('62')) return 'UnionPay';
    return 'Card';
  }

  /// Length plus Luhn checksum, which catches mistyped digits.
  static String? validateNumber(String? input) {
    final digits = (input ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length < 13 || digits.length > 19) {
      return 'Enter the full card number';
    }
    var sum = 0;
    for (var i = 0; i < digits.length; i++) {
      var d = int.parse(digits[digits.length - 1 - i]);
      if (i.isOdd) {
        d *= 2;
        if (d > 9) d -= 9;
      }
      sum += d;
    }
    return sum % 10 == 0 ? null : 'This card number is not valid';
  }

  static String? validateExpiry(String? input, {DateTime? now}) {
    final m = RegExp(r'^(\d{2})/(\d{2})$').firstMatch((input ?? '').trim());
    final month = m == null ? 0 : int.parse(m[1]!);
    if (m == null || month < 1 || month > 12) return 'Use MM/YY';
    final firstInvalidDay = DateTime(2000 + int.parse(m[2]!), month + 1);
    return (now ?? DateTime.now()).isBefore(firstInvalidDay)
        ? null
        : 'This card has expired';
  }

  @override
  void onClose() {
    _authSub?.cancel();
    _cardsSub?.cancel();
    super.onClose();
  }
}
