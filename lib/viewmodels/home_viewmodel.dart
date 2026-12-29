import 'package:flutter/foundation.dart';
import '../models/services/firestore_service.dart';
import '../models/user_model.dart';
import '../models/ride_model.dart';

/// Home ViewModel
/// Handles home screen business logic
class HomeViewModel extends ChangeNotifier {
  final FirestoreService _firestoreService;
  final UserModel user;

  HomeViewModel({
    required FirestoreService firestoreService,
    required this.user,
  }) : _firestoreService = firestoreService {
    _initialize();
  }

  // State
  bool _isLoading = false;
  String? _errorMessage;
  List<RideModel> _rides = [];
  String _selectedFilter = 'all'; // all, pending, completed

  // Getters
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<RideModel> get rides => _rides;
  String get selectedFilter => _selectedFilter;

  List<RideModel> get filteredRides {
    if (_selectedFilter == 'all') return _rides;
    return _rides.where((ride) => ride.status == _selectedFilter).toList();
  }

  /// Initialize home data
  Future<void> _initialize() async {
    await loadRides();
  }

  /// Load user's rides
  Future<void> loadRides() async {
    try {
      _setLoading(true);
      _clearError();

      _rides = await _firestoreService.getUserRides(user.uid);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Request a new ride
  Future<bool> requestRide({
    required String pickup,
    required String dropoff,
    required String rideType,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      final ride = RideModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        pickupLocation: pickup,
        dropoffLocation: dropoff,
        fare: 0.0, // Will be calculated
        rideType: rideType,
        status: 'pending',
        timestamp: DateTime.now(),
      );

      await _firestoreService.createRide(ride);
      await loadRides(); // Reload rides
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Cancel a ride
  Future<bool> cancelRide(String rideId) async {
    try {
      _setLoading(true);
      _clearError();

      await _firestoreService.updateRide(rideId, {'status': 'cancelled'});
      await loadRides(); // Reload rides
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Set filter
  void setFilter(String filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  /// Refresh rides
  Future<void> refresh() async {
    await loadRides();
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
