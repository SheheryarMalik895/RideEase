import 'package:flutter/foundation.dart';
import '../models/services/firestore_service.dart';
import '../models/ride_model.dart';

class RidesViewModel extends ChangeNotifier {
  final FirestoreService _firestoreService;

  RidesViewModel(this._firestoreService);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<RideModel> _rides = [];
  List<RideModel> get rides => _rides;

  RideModel? _currentRide;
  RideModel? get currentRide => _currentRide;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _pickupLocation;
  String? get pickupLocation => _pickupLocation;

  String? _dropoffLocation;
  String? get dropoffLocation => _dropoffLocation;

  String _selectedRideType = 'standard';
  String get selectedRideType => _selectedRideType;

  double _estimatedFare = 0.0;
  double get estimatedFare => _estimatedFare;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  void setPickupLocation(String location) {
    _pickupLocation = location;
    _calculateFare();
    notifyListeners();
  }

  void setDropoffLocation(String location) {
    _dropoffLocation = location;
    _calculateFare();
    notifyListeners();
  }

  void setRideType(String type) {
    _selectedRideType = type;
    _calculateFare();
    notifyListeners();
  }

  void _calculateFare() {
    if (_pickupLocation != null && _dropoffLocation != null) {
      double baseFare = 50.0;
      switch (_selectedRideType) {
        case 'economy':
          _estimatedFare = baseFare * 0.8;
          break;
        case 'standard':
          _estimatedFare = baseFare;
          break;
        case 'premium':
          _estimatedFare = baseFare * 1.5;
          break;
        default:
          _estimatedFare = baseFare;
      }
      notifyListeners();
    }
  }

  Future<void> loadUserRides(String userId) async {
    _setLoading(true);
    _setError(null);
    try {
      _rides = await _firestoreService.getUserRides(userId);
      _setLoading(false);
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
    }
  }

  Future<bool> bookRide(String userId) async {
    if (_pickupLocation == null || _dropoffLocation == null) {
      _setError('Please select pickup and dropoff locations');
      return false;
    }

    _setLoading(true);
    _setError(null);
    try {
      final ride = RideModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        pickupLocation: _pickupLocation!,
        dropoffLocation: _dropoffLocation!,
        fare: _estimatedFare,
        rideType: _selectedRideType,
        status: 'searching',
        timestamp: DateTime.now(),
      );

      await _firestoreService.createRide(ride);
      _currentRide = ride;
      _rides.insert(0, ride);
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  void clearCurrentRide() {
    _currentRide = null;
    _pickupLocation = null;
    _dropoffLocation = null;
    _estimatedFare = 0.0;
    notifyListeners();
  }
}
