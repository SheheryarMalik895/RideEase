import 'package:firebase_auth/firebase_auth.dart';
import '../../app/data/services/firebase_auth_service.dart';

class AuthRepository {
  final FirebaseAuthService _service;

  AuthRepository(this._service);

  Stream<User?> userChanges() => _service.userChanges();

  Future<void> login(String email, String password) async {
    await _service.login(email, password);
  }

  Future<void> signup(String email, String password) async {
    await _service.signup(email, password);
  }

  Future<void> sendPasswordReset(String email) async {
    await _service.sendPasswordReset(email);
  }

  Future<void> sendEmailVerification() async {
    await _service.sendEmailVerification();
  }

  Future<void> changePassword(String newPassword) async {
    await _service.changePassword(newPassword);
  }

  Future<void> logout() async {
    await _service.logout();
  }
}
