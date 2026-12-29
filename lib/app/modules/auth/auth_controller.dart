import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../core/services/backend.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../routes/app_routes.dart';
import '../captain/captain_controller.dart';

class AuthController extends GetxController {
  final isLoading = false.obs;

  bool get isSignedIn => Backend.auth.currentUser != null;

  Future<void> signIn(String email, String password) =>
      _enter('Could not sign in', () async {
        await Backend.auth.signInWithEmailAndPassword(
            email: email.trim(), password: password.trim());
      });

  Future<void> signUp(String name, String email, String password) =>
      _enter('Could not create account', () async {
        final credential = await Backend.auth.createUserWithEmailAndPassword(
            email: email.trim(), password: password.trim());
        await credential.user?.updateDisplayName(name.trim());
        await _saveProfile(credential.user, name: name.trim());
      });

  Future<void> signInWithGoogle() => _enter('Google sign in failed', () async {
        final provider = GoogleAuthProvider()..addScope('email');
        // Popups only exist in browsers; phones need the provider flow.
        final credential = kIsWeb
            ? await Backend.auth.signInWithPopup(provider)
            : await Backend.auth.signInWithProvider(provider);
        await _saveProfile(credential.user);
      });

  Future<bool> sendPasswordReset(String email) async {
    isLoading(true);
    try {
      await Backend.auth.sendPasswordResetEmail(email: email.trim());
      return true;
    } on FirebaseAuthException catch (e) {
      toast('Could not send the link', authMessage(e), error: true);
      return false;
    } finally {
      isLoading(false);
    }
  }

  Future<void> signOut() async {
    try {
      // Riders must not keep seeing a captain who signed out.
      if (Get.isRegistered<CaptainController>()) {
        final captain = Get.find<CaptainController>();
        if (captain.isOnline.value) await captain.goOffline();
      }
      await Backend.auth.signOut();
      Get.offAllNamed(AppRoutes.login);
    } catch (_) {
      toast('Could not sign out', 'Please try again.', error: true);
    }
  }

  Future<void> _enter(String failTitle, Future<void> Function() action) async {
    if (isLoading.value) return;
    isLoading(true);
    try {
      await action();
      Get.offAllNamed(AppRoutes.home);
    } on FirebaseAuthException catch (e) {
      if (!_cancelled.contains(e.code)) {
        toast(failTitle, authMessage(e), error: true);
      }
    } catch (_) {
      toast(failTitle, 'Something went wrong. Please try again.', error: true);
    } finally {
      isLoading(false);
    }
  }

  /// The account already exists at this point, so a failed profile write must
  /// not block the user; ProfileController falls back to the auth details.
  Future<void> _saveProfile(User? user, {String? name}) async {
    if (user == null) return;
    try {
      await Backend.db.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': user.email ?? '',
        if ((name ?? user.displayName ?? '').isNotEmpty)
          'name': name ?? user.displayName,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 6));
    } catch (e) {
      debugPrint('Profile was not saved: $e');
    }
  }

  static const _cancelled = {
    'popup-closed-by-user',
    'cancelled-popup-request',
    'web-context-canceled',
    'web-context-cancelled',
    'canceled',
  };

  @visibleForTesting
  static String authMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Email or password is incorrect.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'email-already-in-use':
        return 'An account with this email already exists. Sign in instead.';
      case 'weak-password':
        return 'Choose a password with at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a few minutes and try again.';
      case 'network-request-failed':
        return 'No internet connection.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled yet.';
      default:
        return e.message ?? 'Please try again.';
    }
  }
}
