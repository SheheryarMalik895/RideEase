import 'package:flutter/foundation.dart';
import '../models/services/firebase_auth_service.dart';
import '../models/services/firestore_service.dart';
import '../models/user_model.dart';

/// Authentication ViewModel
/// Handles login, signup, and authentication state
class AuthViewModel extends ChangeNotifier {
  final FirebaseAuthService _authService;
  final FirestoreService _firestoreService;

  AuthViewModel({
    required FirebaseAuthService authService,
    required FirestoreService firestoreService,
  })  : _authService = authService,
        _firestoreService = firestoreService;

  // State
  bool _isLoading = false;
  String? _errorMessage;
  UserModel? _currentUser;

  // Getters
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;

  /// Sign in with email and password
  Future<bool> signIn(String email, String password) async {
    try {
      _setLoading(true);
      _clearError();

      final credential = await _authService.login(email, password);
      if (credential.user != null) {
        _currentUser = UserModel.fromFirebaseUser(credential.user!);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Sign up with email and password
  Future<bool> signUp(String email, String password, String displayName) async {
    try {
      _setLoading(true);
      _clearError();

      final credential = await _authService.signup(email, password);
      if (credential.user != null) {
        // Update display name
        await credential.user!.updateDisplayName(displayName);

        // Create user document in Firestore
        final newUser = UserModel.fromFirebaseUser(credential.user!);
        final updatedUser = newUser.copyWith(displayName: displayName);
        await _firestoreService.createUser(updatedUser);

        // Send verification email
        await _authService.sendEmailVerification();

        _currentUser = updatedUser;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Send password reset email
  Future<bool> resetPassword(String email) async {
    try {
      _setLoading(true);
      _clearError();

      await _authService.sendPasswordReset(email);
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Change password for current user
  Future<bool> changePassword(String newPassword) async {
    try {
      _setLoading(true);
      _clearError();

      await _authService.changePassword(newPassword);
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      _setLoading(true);
      await _authService.logout();
      _currentUser = null;
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Check auth state
  void checkAuthState() async {
    // Listen to auth state changes
    _authService.userChanges().listen((user) {
      if (user != null) {
        _currentUser = UserModel.fromFirebaseUser(user);
      } else {
        _currentUser = null;
      }
      notifyListeners();
    });
  }

  // Helper methods
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }
}
