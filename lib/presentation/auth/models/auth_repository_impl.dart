import 'package:firebase_auth/firebase_auth.dart';
import '../../../domain/entities/app_user.dart';
import '../../../domain/repository/auth_repository.dart';
import '../models/firebase_auth_service.dart';

class AuthRepositoryImpl implements AuthRepository {
  final FirebaseAuthService _authService;

  AuthRepositoryImpl(this._authService);

  @override
  Stream<AppUser?> get authStateChanges => _authService.authStateChanges().map(
        (user) => user != null ? AppUser.fromFirebaseUser(user) : null,
      );

  @override
  Future<UserCredential> login(String email, String password) =>
      _authService.signIn(email, password);

  @override
  Future<UserCredential> register(String email, String password) =>
      _authService.signUp(email, password);

  @override
  Future<void> resetPassword(String email) =>
      _authService.sendPasswordResetEmail(email);

  @override
  Future<void> verifyEmail() => _authService.sendEmailVerification();

  @override
  Future<void> changePassword(String newPassword) =>
      _authService.changePassword(newPassword);

  @override
  Future<void> logout() => _authService.signOut();

  @override
  AppUser? get currentUser {
    final user = _authService.currentUser;
    return user != null ? AppUser.fromFirebaseUser(user) : null;
  }
}
