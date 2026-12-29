import 'package:firebase_auth/firebase_auth.dart';
import '../entities/app_user.dart';

abstract class AuthRepository {
  Stream<AppUser?> get authStateChanges;
  Future<UserCredential> login(String email, String password);
  Future<UserCredential> register(String email, String password);
  Future<void> resetPassword(String email);
  Future<void> verifyEmail();
  Future<void> changePassword(String newPassword);
  Future<void> logout();
  AppUser? get currentUser;
}
