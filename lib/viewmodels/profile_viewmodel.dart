import 'package:flutter/foundation.dart';
import '../models/services/firebase_auth_service.dart';
import '../models/services/firestore_service.dart';
import '../models/user_model.dart';

/// Profile ViewModel
/// Handles profile screen business logic
class ProfileViewModel extends ChangeNotifier {
  final FirebaseAuthService _authService;
  final FirestoreService _firestoreService;
  UserModel _user;

  ProfileViewModel({
    required FirebaseAuthService authService,
    required FirestoreService firestoreService,
    required UserModel user,
  })  : _authService = authService,
        _firestoreService = firestoreService,
        _user = user;

  // State
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  UserModel get user => _user;

  /// Update display name
  Future<bool> updateDisplayName(String newName) async {
    try {
      _setLoading(true);
      _clearError();

      await _firestoreService.updateUser(_user.uid, {'displayName': newName});

      _user = _user.copyWith(displayName: newName);
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Update photo URL
  Future<bool> updatePhotoURL(String photoURL) async {
    try {
      _setLoading(true);
      _clearError();

      await _firestoreService.updateUser(_user.uid, {'photoURL': photoURL});

      _user = _user.copyWith(photoURL: photoURL);
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Change password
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

  /// Send email verification
  Future<bool> sendEmailVerification() async {
    try {
      _setLoading(true);
      _clearError();

      await _authService.sendEmailVerification();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Reload user data from Firestore
  Future<void> reloadUserData() async {
    try {
      _setLoading(true);
      _clearError();

      final userData = await _firestoreService.getUser(_user.uid);
      if (userData != null) {
        _user = userData;
        notifyListeners();
      }
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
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
