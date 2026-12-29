class RideModel {
  final String id;
  final String pickupLocation;
  final String dropoffLocation;
  final double fare;
  final String rideType;
  final String status;
  final DateTime timestamp;

  RideModel({
    required this.id,
    required this.pickupLocation,
    required this.dropoffLocation,
    required this.fare,
    required this.rideType,
    required this.status,
    required this.timestamp,
  });

  factory RideModel.fromJson(Map<String, dynamic> json) {
    return RideModel(
      id: json['id'] as String,
      pickupLocation: json['pickupLocation'] as String,
      dropoffLocation: json['dropoffLocation'] as String,
      fare: (json['fare'] as num).toDouble(),
      rideType: json['rideType'] as String,
      status: json['status'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'pickupLocation': pickupLocation,
      'dropoffLocation': dropoffLocation,
      'fare': fare,
      'rideType': rideType,
      'status': status,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}
