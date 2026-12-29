import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

class Place {
  final String id;
  final String name;
  final String address;
  final LatLng point;
  final IconData icon;

  const Place(this.id, this.name, this.address, this.point, this.icon);

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    return q.isEmpty ||
        name.toLowerCase().contains(q) ||
        address.toLowerCase().contains(q);
  }
}

class RideType {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final int seats;
  final double baseFare;
  final double perKm;

  const RideType({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.seats,
    required this.baseFare,
    required this.perKm,
  });
}

class PaymentOption {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;

  const PaymentOption(this.id, this.title, this.subtitle, this.icon);

  /// Only the in-app wallet can be charged by the app itself. Everything else
  /// goes from the rider to the captain, who confirms it in the app.
  bool get isWallet => id == 'wallet';
  bool get isTransfer => !isWallet && id != 'cash';
}

class FareQuote {
  final double base;
  final double distance;
  final double platformFee;

  /// What the rider added to the usual fare, or took off.
  final double change;

  const FareQuote(this.base, this.distance, this.platformFee,
      {this.change = 0});

  double get usual => base + distance + platformFee;
  double get total => usual + change;

  /// The same trip for the fare the rider wants to pay.
  FareQuote offering(double fare) =>
      FareQuote(base, distance, platformFee, change: fare - usual);
}

/// Built-in service area, ride types and payment options.
class Catalog {
  Catalog._();

  static const LatLng cityCenter = LatLng(30.6638, 73.1088);
  static const double platformFee = 20;

  /// Shortcuts for Sahiwal, with positions from OpenStreetMap. Everything else
  /// comes from the live search.
  static const List<Place> places = [
    Place('sadar', 'Sadar Bazaar', 'Sadar Bazaar, Sahiwal',
        LatLng(30.66378, 73.10884), Icons.storefront_rounded),
    Place('station', 'Railway Station', 'Railway Station, Sahiwal',
        LatLng(30.65516, 73.10581), Icons.train_rounded),
    Place('farid', 'Farid Town', 'Farid Town, Sahiwal',
        LatLng(30.67661, 73.08233), Icons.home_work_rounded),
    Place('medical', 'Medical College', 'Harappa Road, Sahiwal',
        LatLng(30.66720, 73.07983), Icons.school_rounded),
    Place('comsats', 'COMSATS University', 'COMSATS Road, Sahiwal',
        LatLng(30.63895, 73.14925), Icons.account_balance_rounded),
    Place('civil', 'Civil Hospital', 'Pak Avenue Road, Sahiwal',
        LatLng(30.68293, 73.10318), Icons.local_hospital_rounded),
    Place('stadium', 'Zafar Ali Stadium', 'Church Road, Sahiwal',
        LatLng(30.66029, 73.10007), Icons.stadium_rounded),
    Place('sarafa', 'Sarafa Bazar', 'Sarafa Bazar, Sahiwal',
        LatLng(30.66307, 73.11022), Icons.local_mall_rounded),
    Place('daewoo', 'Daewoo Bus Terminal', 'Service Road, Sahiwal',
        LatLng(30.64792, 73.09586), Icons.directions_bus_rounded),
    Place('college', 'College Chowk', 'College Road, Sahiwal',
        LatLng(30.67308, 73.09251), Icons.signpost_rounded),
  ];

  /// The shortcuts, or nothing when the rider is in another city.
  static List<Place> placesNear(LatLng point) =>
      roadKm(point, cityCenter) < 20 ? places : const [];

  static const List<RideType> rideTypes = [
    RideType(
        id: 'moto',
        name: 'Moto',
        description: 'Fastest way through traffic',
        icon: Icons.two_wheeler_rounded,
        seats: 1,
        baseFare: 50,
        perKm: 25),
    RideType(
        id: 'mini',
        name: 'Mini',
        description: 'Everyday compact car',
        icon: Icons.local_taxi_rounded,
        seats: 4,
        baseFare: 100,
        perKm: 45),
    RideType(
        id: 'sedan',
        name: 'Comfort',
        description: 'Spacious sedan with AC',
        icon: Icons.directions_car_filled_rounded,
        seats: 4,
        baseFare: 150,
        perKm: 60),
    RideType(
        id: 'executive',
        name: 'Executive',
        description: 'Premium car, top-rated captain',
        icon: Icons.airport_shuttle_rounded,
        seats: 4,
        baseFare: 300,
        perKm: 100),
  ];

  static const List<PaymentOption> payments = [
    PaymentOption(
        'cash', 'Cash', 'Hand it to your captain', Icons.payments_rounded),
    PaymentOption('wallet', 'RideEase Wallet', 'Paid from your balance',
        Icons.account_balance_wallet_rounded),
    PaymentOption('easypaisa', 'Easypaisa', 'Send it to your captain\'s number',
        Icons.phone_android_rounded),
    PaymentOption('jazzcash', 'JazzCash', 'Send it to your captain\'s number',
        Icons.smartphone_rounded),
    PaymentOption('sadapay', 'SadaPay', 'Send it to your captain\'s number',
        Icons.credit_card_rounded),
    PaymentOption('nayapay', 'NayaPay', 'Send it to your captain\'s number',
        Icons.send_to_mobile_rounded),
  ];

  static const List<String> topUpMethods = [
    'Easypaisa',
    'JazzCash',
    'SadaPay',
    'NayaPay',
    'Bank transfer',
  ];

  /// Straight-line distance with a factor for real roads, in km.
  static double roadKm(LatLng a, LatLng b) {
    const earthKm = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(b.latitude - a.latitude);
    final dLng = rad(b.longitude - a.longitude);
    final h = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(a.latitude)) *
            math.cos(rad(b.latitude)) *
            math.pow(math.sin(dLng / 2), 2);
    return earthKm * 2 * math.asin(math.sqrt(h)) * 1.3;
  }

  /// City average of 28 km/h, never less than two minutes.
  static int minutesFor(double km) => math.max(2, (km / 28 * 60).round());

  static FareQuote quote(RideType type, double km) =>
      FareQuote(type.baseFare, type.perKm * km, platformFee);
}
