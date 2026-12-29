import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../data/repositories/auth_repository.dart';
import 'package:flutter/material.dart';

class AuthController extends GetxController {
  final AuthRepository _authRepository;

  AuthController(this._authRepository);

  final Rx<User?> firebaseUser = Rx<User?>(null);
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    firebaseUser.bindStream(_authRepository.userChanges());
    super.onInit();
  }

  Future<void> login(String email, String password) async {
    if (email.isEmpty || password.isEmpty) {
      _error("Email and password cannot be empty");
      return;
    }

    try {
      isLoading.value = true;
      await _authRepository.login(email, password);

      // Check if user document exists, if not create it
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (!userDoc.exists) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .set({
            'name': user.displayName ?? email.split('@')[0],
            'email': email,
            'profileImageUrl': user.photoURL,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }

      _success("Logged in successfully");
    } catch (e) {
      _error(e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> signup(String email, String password) async {
    try {
      isLoading.value = true;
      await _authRepository.signup(email, password);

      // Create user document in Firestore automatically
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'name': email.split('@')[0], // Use email prefix as default name
          'email': email,
          'profileImageUrl': null,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      await _authRepository.sendEmailVerification();
      _success("Account created successfully!");
    } catch (e) {
      _error(e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> sendPasswordReset(String email) async {
    if (email.isEmpty) {
      _error("Email cannot be empty");
      return;
    }

    try {
      isLoading.value = true;
      await _authRepository.sendPasswordReset(email);
      _success("Reset link sent to your email");
    } catch (e) {
      _error(e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> sendEmailVerification() async {
    try {
      await _authRepository.sendEmailVerification();
      _success("Verification link sent");
    } catch (e) {
      _error(e.toString());
    }
  }

  Future<void> changePassword(String newPassword) async {
    if (newPassword.isEmpty) {
      _error("Password cannot be empty");
      return;
    }

    try {
      isLoading.value = true;
      await _authRepository.changePassword(newPassword);
      _success("Password updated successfully");
    } catch (e) {
      _error(e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    try {
      await _authRepository.logout();
      _success("Logged out successfully");
    } catch (e) {
      _error(e.toString());
    }
  }

  void _error(String message) {
    Get.snackbar("Error", message,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM);
  }

  void _success(String message) {
    Get.snackbar("Success", message,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM);
  }
}
